//
// SPDX-FileCopyrightText: 2022 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import UIKit

@objcMembers class ReactionsViewCell: UICollectionViewCell {

    @IBOutlet weak var label: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        label.layer.cornerRadius = 15
        label.clipsToBounds = true
        label.textColor = defaultTextColor()
        label.backgroundColor = defaultBackgroundColor()
        label.accessibilityTraits.remove(.selected)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        label.text = ""
        label.accessibilityTraits.remove(.selected)
        label.textColor = defaultTextColor()
        label.backgroundColor = defaultBackgroundColor()
    }

    func defaultTextColor() -> UIColor {
        return .label
    }

    func defaultBackgroundColor() -> UIColor {
        return chatBubbleCardFill
    }

    func highlightedTextColor() -> UIColor {
        return .label
    }

    func highlightedBackgroundColor() -> UIColor {
        return NCAppBranding.getDynamicColor(
            UIColor(red: 0.89, green: 0.79, blue: 0.68, alpha: 1),
            withDarkMode: UIColor(red: 0.39, green: 0.32, blue: 0.25, alpha: 1)
        )
    }

    static func sizeForReaction(reaction: NCChatReaction) -> CGSize {
        let text = textForReaction(reaction: reaction)
        var size = CGSize(width: text.width(withConstrainedHeight: 30, font: .systemFont(ofSize: 13.0)), height: 30)
        size.width += 20
        return size
    }

    static func textForReaction(reaction: NCChatReaction) -> String {
        return reaction.reaction + " " + String(reaction.count)
    }

    func setReaction(reaction: NCChatReaction) {
        label.text = ReactionsViewCell.textForReaction(reaction: reaction)
        label.textColor = reaction.userReacted ? highlightedTextColor() : defaultTextColor()
        label.backgroundColor = reaction.userReacted ? highlightedBackgroundColor() : defaultBackgroundColor()
        if reaction.userReacted {
            label.accessibilityTraits.insert(.selected)
        } else {
            label.accessibilityTraits.remove(.selected)
        }
    }

}

extension String {
    func height(withConstrainedWidth width: CGFloat, font: UIFont) -> CGFloat {
        let constraintRect = CGSize(width: width, height: .greatestFiniteMagnitude)
        let boundingBox = self.boundingRect(with: constraintRect, options: .usesLineFragmentOrigin, attributes: [.font: font], context: nil)
        return ceil(boundingBox.height)
    }

    func width(withConstrainedHeight height: CGFloat, font: UIFont) -> CGFloat {
        let constraintRect = CGSize(width: .greatestFiniteMagnitude, height: height)
        let boundingBox = self.boundingRect(with: constraintRect, options: .usesLineFragmentOrigin, attributes: [.font: font], context: nil)
        return ceil(boundingBox.width)
    }
}
