//
// SPDX-FileCopyrightText: 2026 DecoderSecure
// SPDX-License-Identifier: GPL-3.0-or-later
//

import UIKit

/// A read-only preview. It does not join the room, change read markers, or clear notifications.
final class RoomHistoryPreviewController: UIViewController {
    private let room: NCRoom
    private let account: TalkAccount
    private let messagesStack = UIStackView()
    private let statusLabel = UILabel()
    private let spinner = UIActivityIndicatorView(style: .medium)
    private var request: URLSessionDataTask?

    init(room: NCRoom, account: TalkAccount) {
        self.room = room
        self.account = account
        super.init(nibName: nil, bundle: nil)
        preferredContentSize = CGSize(width: 320, height: 340)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        request?.cancel()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = NCAppBranding.backgroundColor()
        view.accessibilityIdentifier = "ConversationHistoryPreview"
        view.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)

        let heading = UILabel()
        heading.text = room.displayName
        heading.font = .preferredFont(forTextStyle: .headline)
        heading.adjustsFontForContentSizeCategory = true
        heading.accessibilityTraits.insert(.header)
        heading.numberOfLines = 2

        statusLabel.font = .preferredFont(forTextStyle: .footnote)
        statusLabel.adjustsFontForContentSizeCategory = true
        statusLabel.textColor = .secondaryLabel
        statusLabel.numberOfLines = 0
        statusLabel.isHidden = true
        spinner.hidesWhenStopped = true
        spinner.color = NCAppBranding.elementColor()

        let body = UIScrollView()
        body.showsVerticalScrollIndicator = false
        messagesStack.axis = .vertical
        messagesStack.spacing = 8
        messagesStack.translatesAutoresizingMaskIntoConstraints = false
        body.addSubview(messagesStack)

        let header = UIStackView(arrangedSubviews: [heading, spinner])
        header.alignment = .center
        header.spacing = 8
        let layout = UIStackView(arrangedSubviews: [header, statusLabel, body])
        layout.axis = .vertical
        layout.spacing = 12
        layout.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(layout)

        let margins = view.layoutMarginsGuide
        NSLayoutConstraint.activate([
            layout.topAnchor.constraint(equalTo: margins.topAnchor),
            layout.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
            layout.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            layout.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            messagesStack.topAnchor.constraint(equalTo: body.contentLayoutGuide.topAnchor),
            messagesStack.bottomAnchor.constraint(equalTo: body.contentLayoutGuide.bottomAnchor),
            messagesStack.leadingAnchor.constraint(equalTo: body.contentLayoutGuide.leadingAnchor),
            messagesStack.trailingAnchor.constraint(equalTo: body.contentLayoutGuide.trailingAnchor),
            messagesStack.widthAnchor.constraint(equalTo: body.frameLayoutGuide.widthAnchor)
        ])

        if let lastMessage = room.lastMessage {
            updateMessages([lastMessage])
        }
        loadMessages()
    }

    private func loadMessages() {
        spinner.startAnimating()
        request = NCAPIController.sharedInstance().receiveChatMessages(
            ofRoom: room.token, fromLastMessageId: 0, inThread: 0,
            history: true, includeLastMessage: false, timeout: false, limit: 12,
            lastCommonReadMessage: 0, setReadMarker: false, markNotificationsAsRead: false,
            updateStatus: false, forAccount: account
        ) { [weak self] messages, _, _, error, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.spinner.stopAnimating()
                if let messages {
                    self.updateMessages(messages.compactMap { NCChatMessage(dictionary: $0, andAccountId: self.account.accountId) })
                } else if error != nil {
                    self.showUnavailableIfEmpty()
                } else if self.messagesStack.arrangedSubviews.isEmpty {
                    self.updateMessages([])
                }
            }
        }
        if request == nil {
            spinner.stopAnimating()
            showUnavailableIfEmpty()
        }
    }

    private func updateMessages(_ messages: [NCChatMessage]) {
        messagesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let recent = messages.sorted { $0.messageId < $1.messageId }.compactMap(messageRow).suffix(5)
        recent.forEach { messagesStack.addArrangedSubview($0) }
        statusLabel.text = NSLocalizedString("No recent messages", comment: "Empty conversation preview")
        statusLabel.isHidden = !recent.isEmpty
    }

    private func showUnavailableIfEmpty() {
        guard messagesStack.arrangedSubviews.isEmpty else { return }
        statusLabel.text = NSLocalizedString("Could not load the preview", comment: "Conversation history preview")
        statusLabel.isHidden = false
    }

    private func messageRow(_ message: NCChatMessage) -> UIView? {
        guard !message.isSystemMessage, !message.isDeletedMessage, !message.isThreadMessage() else { return nil }
        let preview = message.messageForLastMessagePreview()?.string
            .replacingOccurrences(of: "\u{FFFC}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let messageText = message.isVoiceMessage ? NSLocalizedString("Voice message", comment: "Conversation history preview") : preview
        guard let messageText, !messageText.isEmpty else { return nil }

        let own = message.isMessage(from: account.userId)
        let text = UILabel()
        text.text = messageText
        text.textColor = .label
        text.font = .preferredFont(forTextStyle: .subheadline)
        text.adjustsFontForContentSizeCategory = true
        text.numberOfLines = 2

        let details = UILabel()
        let time = NCUtils.getTime(fromDate: Date(timeIntervalSince1970: TimeInterval(message.timestamp)))
        let author = own ? "" : (message.actorDisplayName ?? "")
        details.text = [author, time].filter { !$0.isEmpty }.joined(separator: " · ")
        details.numberOfLines = 1
        details.font = .preferredFont(forTextStyle: .caption2)
        details.adjustsFontForContentSizeCategory = true
        details.textColor = NCAppBranding.chatMetadataColor(isOwnMessage: own)

        let bubble = UIStackView(arrangedSubviews: [text, details])
        bubble.axis = .vertical
        bubble.spacing = 3
        bubble.isLayoutMarginsRelativeArrangement = true
        bubble.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 7, leading: 11, bottom: 7, trailing: 11)
        bubble.backgroundColor = NCAppBranding.chatBubbleColor(isOwnMessage: own)
        bubble.layer.cornerRadius = 12
        bubble.layer.cornerCurve = .continuous
        bubble.translatesAutoresizingMaskIntoConstraints = false

        let row = UIView()
        row.addSubview(bubble)
        NSLayoutConstraint.activate([
            bubble.topAnchor.constraint(equalTo: row.topAnchor),
            bubble.bottomAnchor.constraint(equalTo: row.bottomAnchor),
            bubble.widthAnchor.constraint(lessThanOrEqualTo: row.widthAnchor, multiplier: 0.88),
            own ? bubble.trailingAnchor.constraint(equalTo: row.trailingAnchor) : bubble.leadingAnchor.constraint(equalTo: row.leadingAnchor)
        ])
        return row
    }
}
