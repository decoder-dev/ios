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

    private func commonInit() {
        Bundle.main.loadNibNamed("PlaceholderView", owner: self, options: nil)

        self.addSubview(self.contentView)
        self.contentView.frame = self.bounds

        placeholderTextView.font = .preferredFont(forTextStyle: .body)
        placeholderTextView.textColor = .label
        placeholderTextView.adjustsFontForContentSizeCategory = true

        actionButton.setTitle(NSLocalizedString("Start chat", comment: ""), for: .normal)
        actionButton.setTitleColor(.white, for: .normal)
        actionButton.backgroundColor = NCAppBranding.brandColor()
        actionButton.layer.cornerRadius = 12
        actionButton.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        actionButton.titleLabel?.adjustsFontForContentSizeCategory = true
        actionButton.accessibilityLabel = NSLocalizedString("Start a new chat", comment: "")
        actionButton.addTarget(self, action: #selector(startChatTapped), for: .touchUpInside)
        actionButton.translatesAutoresizingMaskIntoConstraints = false
        placeholderView.addSubview(actionButton)

        // The XIB predates the action button. Release the text view's bottom
        // constraint so the button can participate in the same vertical layout.
        for constraint in placeholderView.constraints where constraint.identifier == "8lK-bu-TwT" {
            constraint.isActive = false
        }

        NSLayoutConstraint.activate([
            actionButton.topAnchor.constraint(equalTo: placeholderTextView.bottomAnchor, constant: 16),
            actionButton.bottomAnchor.constraint(equalTo: placeholderView.safeAreaLayoutGuide.bottomAnchor),
            actionButton.centerXAnchor.constraint(equalTo: placeholderView.centerXAnchor),
            actionButton.leadingAnchor.constraint(greaterThanOrEqualTo: placeholderView.leadingAnchor, constant: 24),
            actionButton.trailingAnchor.constraint(lessThanOrEqualTo: placeholderView.trailingAnchor, constant: -24),
            actionButton.heightAnchor.constraint(equalToConstant: 46)
        ])
    }

    func setImage(_ image: UIImage?) {
        self.placeholderImage.image = image?.withRenderingMode(.alwaysTemplate)
        self.placeholderImage.contentMode = .scaleAspectFit
        self.placeholderImage.tintColor = NCAppBranding.placeholderColor()
    }

    func showError(message: String) {
        isErrorState = true
        loadingView.stopAnimating()
        loadingView.isHidden = true
        setImage(UIImage(systemName: "wifi.exclamationmark"))
        placeholderTextView.text = message
        placeholderView.isHidden = false
        actionButton.isHidden = true
    }

    @objc private func startChatTapped() {
        onStartChat?()
    }
}
