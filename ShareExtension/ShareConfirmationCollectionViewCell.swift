// SPDX-FileCopyrightText: 2020 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import UIKit
import QuickLookThumbnailing

class ShareConfirmationCollectionViewCell: UICollectionViewCell {

    static let reuseIdentifier = "ShareConfirmationCell"
    private let previewView = UIImageView()
    private let fileIcon = UIImageView()
    private let nameLabel = UILabel()
    private let metadataLabel = UILabel()
    var previewRequest: QLThumbnailGenerator.Request?

    override init(frame: CGRect) {
        super.init(frame: frame)

        previewView.contentMode = .scaleAspectFit
        previewView.isHidden = true
        previewView.clipsToBounds = true
        previewView.layer.cornerRadius = 12

        let iconView = UIView()
        iconView.backgroundColor = NCAppBranding.backgroundColor()
        iconView.layer.cornerRadius = 13
        iconView.addSubview(fileIcon)
        fileIcon.translatesAutoresizingMaskIntoConstraints = false
        fileIcon.contentMode = .scaleAspectFit
        fileIcon.tintColor = NCAppBranding.elementColor()

        nameLabel.font = .preferredFont(forTextStyle: .headline)
        nameLabel.numberOfLines = 2
        nameLabel.lineBreakMode = .byTruncatingMiddle
        nameLabel.accessibilityIdentifier = "ShareAttachmentName"
        metadataLabel.font = .preferredFont(forTextStyle: .footnote)
        metadataLabel.textColor = .secondaryLabel
        for label in [nameLabel, metadataLabel] {
            label.adjustsFontForContentSizeCategory = true
        }

        let labels = UIStackView(arrangedSubviews: [nameLabel, metadataLabel])
        labels.axis = .vertical
        labels.spacing = 4

        let fileInfo = UIStackView(arrangedSubviews: [iconView, labels])
        fileInfo.alignment = .center
        fileInfo.spacing = 12

        let card = UIStackView(arrangedSubviews: [previewView, fileInfo])
        card.axis = .vertical
        card.spacing = 12
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = .init(top: 14, leading: 14, bottom: 14, trailing: 14)
        card.backgroundColor = NCAppBranding.surfaceColor()
        card.layer.cornerRadius = 18
        card.layer.cornerCurve = .continuous
        card.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(card)

        let fullWidth = card.widthAnchor.constraint(equalTo: contentView.widthAnchor, constant: -32)
        fullWidth.priority = .defaultHigh
        let availableWidth = card.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, constant: -32)
        availableWidth.priority = .init(999)
        let previewHeight = previewView.heightAnchor.constraint(equalTo: contentView.heightAnchor, multiplier: 0.64)
        previewHeight.priority = .defaultHigh
        let previewHeightLimit = previewView.heightAnchor.constraint(lessThanOrEqualToConstant: 380)
        previewHeightLimit.priority = .init(999)
        let fitAboveKeyboard = card.heightAnchor.constraint(lessThanOrEqualTo: contentView.heightAnchor, constant: -8)
        fitAboveKeyboard.priority = .init(999)

        NSLayoutConstraint.activate([
            fullWidth, availableWidth, previewHeight, previewHeightLimit, fitAboveKeyboard,
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 520),
            card.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 48),
            iconView.heightAnchor.constraint(equalTo: iconView.widthAnchor),
            fileIcon.widthAnchor.constraint(equalToConstant: 24),
            fileIcon.heightAnchor.constraint(equalTo: fileIcon.widthAnchor),
            fileIcon.centerXAnchor.constraint(equalTo: iconView.centerXAnchor),
            fileIcon.centerYAnchor.constraint(equalTo: iconView.centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        cancelPreview()
        previewView.image = nil
        previewView.isHidden = true
        nameLabel.text = nil
        metadataLabel.text = nil
    }

    func configure(with item: ShareItem) {
        cancelPreview()
        previewView.image = nil
        previewView.isHidden = true

        let fileName = item.fileName ?? ""
        let fileExtension = (fileName as NSString).pathExtension.uppercased()
        let icon = fileExtension == "IPA" ? UIImage(systemName: "shippingbox") : item.placeholderImage
        fileIcon.image = (icon ?? UIImage(systemName: "doc"))?.withRenderingMode(.alwaysTemplate)
        nameLabel.text = fileName

        var details = [fileExtension].filter { !$0.isEmpty }
        if let url = item.fileURL, let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize {
            details.append(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file))
        }
        metadataLabel.text = details.joined(separator: " · ")
        metadataLabel.isHidden = details.isEmpty
    }

    func setPreviewImage(_ image: UIImage, for request: QLThumbnailGenerator.Request) {
        guard previewRequest === request else { return }
        previewView.image = image
        previewView.isHidden = false
    }

    private func cancelPreview() {
        if let previewRequest {
            QLThumbnailGenerator.shared.cancel(previewRequest)
            self.previewRequest = nil
        }
    }
}
