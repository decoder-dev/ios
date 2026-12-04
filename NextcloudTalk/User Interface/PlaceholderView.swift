//
// SPDX-FileCopyrightText: 2020 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import UIKit

@objcMembers class PlaceholderView: UIView {

    @IBOutlet var contentView: UIView!
    @IBOutlet weak var placeholderView: UIView!
    @IBOutlet weak var placeholderImage: UIImageView!
    @IBOutlet weak var placeholderTextView: UITextView!
    @IBOutlet weak var loadingView: UIActivityIndicatorView!
    @IBOutlet private var placeholderTopConstraint: NSLayoutConstraint!
    @IBOutlet private var placeholderBottomConstraint: NSLayoutConstraint!

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        commonInit()
    }

    // The style is unused, kept because every call site passes one
    convenience init(for style: UITableView.Style) {
        self.init(frame: .zero)
    }

    var onStartChat: (() -> Void)?
    var isErrorState = false

    private let actionButton = UIButton(type: .system)
    private var actionButtonBottomConstraint: NSLayoutConstraint!
    private var centeredTextBottomConstraint: NSLayoutConstraint?
    private var centeredContentBottomLimit: NSLayoutConstraint?

    private func commonInit() {
        Bundle.main.loadNibNamed("PlaceholderView", owner: self, options: nil)

        self.addSubview(self.contentView)
        self.contentView.frame = self.bounds

        placeholderTextView.font = .preferredFont(forTextStyle: .body)
        placeholderTextView.textColor = .label
        placeholderTextView.adjustsFontForContentSizeCategory = true
        placeholderTextView.isAccessibilityElement = true

        var configuration = UIButton.Configuration.filled()
        configuration.title = NSLocalizedString("Start chat", comment: "")
        configuration.baseForegroundColor = .white
        configuration.baseBackgroundColor = NCAppBranding.brandColor()
        configuration.cornerStyle = .fixed
        configuration.background.cornerRadius = 12
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20)
        configuration.titleLineBreakMode = .byWordWrapping
        actionButton.configuration = configuration
        actionButton.titleLabel?.adjustsFontForContentSizeCategory = true
        actionButton.accessibilityIdentifier = "EmptyConversationsStartChat"
        actionButton.accessibilityLabel = NSLocalizedString("Start a new chat", comment: "")
        actionButton.addTarget(self, action: #selector(startChatTapped), for: .touchUpInside)
        actionButton.isHidden = true
        actionButton.translatesAutoresizingMaskIntoConstraints = false
        placeholderView.addSubview(actionButton)

        // The XIB predates the action button. Remove its fixed text height and
        // bottom pinning by anchors; XIB object IDs are not constraint identifiers.
        let obsoleteTextConstraints = placeholderView.constraints.filter { constraint in
            let pinsTextFromFirstItem = (constraint.firstItem as? UIView) === placeholderTextView &&
                (constraint.firstAttribute == .height || constraint.firstAttribute == .bottom)
            let pinsTextFromSecondItem = (constraint.secondItem as? UIView) === placeholderTextView &&
                (constraint.secondAttribute == .height || constraint.secondAttribute == .bottom)
            return pinsTextFromFirstItem || pinsTextFromSecondItem
        }
        NSLayoutConstraint.deactivate(obsoleteTextConstraints)
        placeholderTextView.isScrollEnabled = false

        actionButtonBottomConstraint = actionButton.bottomAnchor.constraint(equalTo: placeholderView.safeAreaLayoutGuide.bottomAnchor)
        NSLayoutConstraint.activate([
            actionButton.topAnchor.constraint(equalTo: placeholderTextView.bottomAnchor, constant: 16),
            actionButtonBottomConstraint,
            actionButton.centerXAnchor.constraint(equalTo: placeholderView.centerXAnchor),
            actionButton.leadingAnchor.constraint(greaterThanOrEqualTo: placeholderView.leadingAnchor, constant: 24),
            actionButton.trailingAnchor.constraint(lessThanOrEqualTo: placeholderView.trailingAnchor, constant: -24),
            actionButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 46)
        ])
    }

    func centerContentInSafeArea() {
        NSLayoutConstraint.deactivate([placeholderTopConstraint, placeholderBottomConstraint])

        let safeArea = contentView.safeAreaLayoutGuide
        let center = placeholderView.centerYAnchor.constraint(equalTo: safeArea.centerYAnchor)
        center.priority = .defaultLow
        let bottomLimit = placeholderView.bottomAnchor.constraint(lessThanOrEqualTo: safeArea.bottomAnchor, constant: -16)
        centeredContentBottomLimit = bottomLimit
        centeredTextBottomConstraint = placeholderTextView.bottomAnchor.constraint(equalTo: placeholderView.bottomAnchor)

        NSLayoutConstraint.activate([
            center,
            placeholderView.topAnchor.constraint(greaterThanOrEqualTo: safeArea.topAnchor, constant: 16),
            bottomLimit,
            placeholderImage.topAnchor.constraint(equalTo: placeholderView.topAnchor)
        ])
        setStartChatButtonVisible(!actionButton.isHidden)
    }

    func setBottomObstruction(_ height: CGFloat) {
        let bottomLimit = -16 - max(0, height)
        if let centeredContentBottomLimit, centeredContentBottomLimit.constant != bottomLimit {
            centeredContentBottomLimit.constant = bottomLimit
            contentView.setNeedsLayout()
        }
    }

    func setImage(_ image: UIImage?) {
        self.placeholderImage.image = image?.withRenderingMode(.alwaysTemplate)
        self.placeholderImage.contentMode = .scaleAspectFit
        self.placeholderImage.tintColor = NCAppBranding.placeholderColor()
    }

    func setStartChatButtonVisible(_ visible: Bool) {
        actionButton.isHidden = !visible
        guard let centeredTextBottomConstraint else { return }

        if visible {
            centeredTextBottomConstraint.isActive = false
            actionButtonBottomConstraint.isActive = true
        } else {
            actionButtonBottomConstraint.isActive = false
            centeredTextBottomConstraint.isActive = true
        }
    }

    func showError(message: String) {
        isErrorState = true
        loadingView.stopAnimating()
        loadingView.isHidden = true
        setImage(UIImage(systemName: "wifi.exclamationmark"))
        placeholderTextView.text = message
        placeholderView.isHidden = false
        setStartChatButtonVisible(false)
    }

    @objc private func startChatTapped() {
        onStartChat?()
    }
}
