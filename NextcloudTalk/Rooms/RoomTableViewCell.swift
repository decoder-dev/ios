//
// SPDX-FileCopyrightText: 2024 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation

@objcMembers public class RoomTableViewCell: UITableViewCell {

    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var avatarView: AvatarView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var unreadMessagesView: BadgeView!
    @IBOutlet weak var dateLabel: UILabel!

    public static var identifier = "RoomCellIdentifier"
    public static var nibName = "RoomTableViewCell"

    public var roomToken: String?
    public var titleOnly = false {
        didSet {
            self.subtitleLabel.isHidden = self.titleOnly
        }
    }

    public override func awakeFromNib() {
        super.awakeFromNib()

        if UIView.userInterfaceLayoutDirection(for: self.dateLabel.semanticContentAttribute) == .rightToLeft {
            self.dateLabel.textAlignment = .left
        } else {
            self.dateLabel.textAlignment = .right
        }

        self.containerView.layer.cornerRadius = 14
        self.containerView.layer.cornerCurve = .continuous
        self.containerView.layer.masksToBounds = true
        self.titleLabel.adjustsFontForContentSizeCategory = true
        self.subtitleLabel.adjustsFontForContentSizeCategory = true
        self.dateLabel.adjustsFontForContentSizeCategory = true
        self.subtitleLabel.lineBreakMode = .byTruncatingTail
        self.dateLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        self.selectionStyle = .none
    }

    public override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        self.updateBackground()
    }

    public override func prepareForReuse() {
        super.prepareForReuse()

        self.avatarView.prepareForReuse()

        // Reset attributedText before text seems to make a difference
        // https://stackoverflow.com/a/58631165/10976375
        self.subtitleLabel.attributedText = nil
        self.subtitleLabel.text = nil
        self.dateLabel.attributedText = nil
        self.dateLabel.text = nil
        self.titleOnly = false
        self.accessibilityIdentifier = nil

        self.unreadMessagesView.setBadgeNumber(0)
        self.unreadMessagesView.isHidden = true
        self.containerView.backgroundColor = .clear
    }

    public override func setSelected(_ selected: Bool, animated: Bool) {
        // Ignore deselection if this is the cell for the currently selected room
        // E.g. prevent automatic deselection when bringing up swipe actions of cell
        if !selected, NCUserInterfaceController.sharedInstance().roomsTableViewController.selectedRoomToken == self.roomToken {
            return
        }

        // Without this, isSelected always reports false: its setter calls into this method
        super.setSelected(selected, animated: animated)

        self.updateBackground()
    }

    private func updateBackground() {
        self.containerView?.backgroundColor = self.isSelected || self.isHighlighted ? NCAppBranding.elementColorBackground() : .clear
    }

    public func setUnread(messages number: Int, mentioned: Bool, groupMentioned: Bool) {
        self.unreadMessagesView.badgeColor = NCAppBranding.brandColor()
        self.unreadMessagesView.badgeTextColor = NCAppBranding.brandTextColor()

        if mentioned {
            self.unreadMessagesView.badgeHighlightStyle = .important
        } else if groupMentioned {
            self.unreadMessagesView.badgeHighlightStyle = .border
        } else if number > 0 {
            self.unreadMessagesView.badgeHighlightStyle = .none
        }

        self.unreadMessagesView.setBadgeNumber(number)
        self.unreadMessagesView.isHidden = number == 0
        self.unreadMessagesView.isAccessibilityElement = number > 0
        self.unreadMessagesView.accessibilityLabel = NSLocalizedString("Unread messages", comment: "")
        self.unreadMessagesView.accessibilityValue = number > 0 ? number.formatted() : nil
        self.dateLabel.textColor = number > 0 ? NCAppBranding.elementColor() : .secondaryLabel

        if number > 0 {
            self.titleLabel.font = UIFont.preferredFont(for: .headline, weight: .bold)
            self.dateLabel.font = UIFont.preferredFont(for: .footnote, weight: .semibold)
        } else {
            self.titleLabel.font = UIFont.preferredFont(forTextStyle: .headline)
            self.dateLabel.font = UIFont.preferredFont(forTextStyle: .footnote)
        }
    }
}
