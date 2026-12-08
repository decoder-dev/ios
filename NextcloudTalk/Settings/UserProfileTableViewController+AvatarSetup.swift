//
// SPDX-FileCopyrightText: 2022 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import UIKit

extension UserProfileTableViewController {

    func avatarHeaderView() -> UIView? {
        if !isEditable {
            return profileSummaryHeader()
        }

        let headerView = AvatarEditView()
        headerView.delegate = self

        headerView.avatarImageView?.image = NCAPIController.sharedInstance().userProfileImage(forAccount: account, withStyle: self.traitCollection.userInterfaceStyle)
        headerView.tintColor = NCAppBranding.elementColor()

        headerView.nameLabel?.text = account.userDisplayName
        headerView.nameLabel?.isHidden = self.isEditable

        let avatarScopeImage = self.imageForScope(scope: account.avatarScope)?.applyingSymbolConfiguration(iconHeaderConfiguration)
        headerView.scopeButton?.tag = kAvatarScopeButtonTag
        headerView.scopeButton?.setImage(avatarScopeImage, for: .normal)
        headerView.scopeButton?.addTarget(self, action: #selector(showScopeSelectionDialog(_:)), for: .touchUpInside)
        headerView.scopeButton?.isHidden = !(isEditable && showScopes)

        headerView.editView?.isHidden = !(isEditable && NCDatabaseManager.sharedInstance().serverHasTalkCapability(.tempUserAvatarAPI, forAccountId: account.accountId))

        // Avatar emojis are not allowed for now
        headerView.emojiButton.isHidden = true
        // Removal is only allowed for custom avatars
        headerView.trashButton.isHidden = !account.hasCustomAvatar

        // Need to have an explicit size here for the header view
        let size = headerView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        headerView.frame = CGRect(origin: .zero, size: size)
        return headerView
    }

    private func profileSummaryHeader() -> UIView {
        let avatar = UIImageView(image: NCAPIController.sharedInstance().userProfileImage(forAccount: account, withStyle: traitCollection.userInterfaceStyle))
        avatar.contentMode = .scaleAspectFill
        avatar.backgroundColor = NCAppBranding.elementColorBackground()
        avatar.layer.cornerRadius = 36
        avatar.clipsToBounds = true
        avatar.widthAnchor.constraint(equalToConstant: 72).isActive = true
        avatar.heightAnchor.constraint(equalTo: avatar.widthAnchor).isActive = true

        let name = UILabel()
        name.text = account.userDisplayName.isEmpty ? account.userId : account.userDisplayName
        name.font = .preferredFont(forTextStyle: .title2)
        name.accessibilityTraits.insert(.header)

        let server = UILabel()
        server.text = URL(string: account.server)?.host ?? account.server
        server.font = .preferredFont(forTextStyle: .subheadline)
        server.textColor = .secondaryLabel

        for label in [name, server] {
            label.numberOfLines = 0
            label.textAlignment = .center
            label.adjustsFontForContentSizeCategory = true
        }

        let card = UIStackView(arrangedSubviews: [avatar, name, server])
        card.axis = .vertical
        card.alignment = .center
        card.spacing = 4
        card.setCustomSpacing(12, after: avatar)
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = .init(top: 18, leading: 16, bottom: 18, trailing: 16)
        card.backgroundColor = NCAppBranding.surfaceColor()
        card.layer.cornerRadius = 20
        card.layer.cornerCurve = .continuous
        card.translatesAutoresizingMaskIntoConstraints = false

        let header = UIView()
        header.addSubview(card)
        NSLayoutConstraint.activate([
            card.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            card.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -20),
            card.topAnchor.constraint(equalTo: header.topAnchor, constant: 8),
            card.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -12)
        ])
        return header
    }

    func checkAndPresentCamera() {
        // https://stackoverflow.com/a/20464727/2512312
        let mediaType: String = AVMediaType.video.rawValue
        let authStatus = AVCaptureDevice.authorizationStatus(for: AVMediaType(mediaType))
        if authStatus == AVAuthorizationStatus.authorized {
            self.presentCamera()
            return
        } else if authStatus == AVAuthorizationStatus.notDetermined {
            AVCaptureDevice.requestAccess(for: AVMediaType(mediaType)) { granted in
                if granted {
                    self.presentCamera()
                }
            }
            return
        }
        let alertTitle = NSLocalizedString("Could not access camera", comment: "")
        let alertMessage = NSLocalizedString("Camera access is not allowed. Check your settings.", comment: "")
        let alert = UIAlertController(title: alertTitle, message: alertMessage, preferredStyle: .alert)
        let okButton = UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default, handler: nil)
        alert.addAction(okButton)
        NCUserInterfaceController.sharedInstance().presentAlertViewController(alert)
    }

    func presentCamera() {
        DispatchQueue.main.async {
            self.imagePicker = UIImagePickerController()
            if let imagePicker = self.imagePicker {
                imagePicker.sourceType = .camera
                imagePicker.delegate = self
                self.present(imagePicker, animated: true)
            }
        }
    }

    func presentPhotoLibrary() {
        DispatchQueue.main.async {
            self.imagePicker = UIImagePickerController()
            if let imagePicker = self.imagePicker {
                imagePicker.sourceType = .photoLibrary
                imagePicker.delegate = self
                self.present(imagePicker, animated: true)
            }
        }
    }

    func sendUserProfileImage(image: UIImage) {
        NCAPIController.sharedInstance().setUserProfileImage(image, forAccount: account) { error in
            if error == nil {
                self.refreshUserProfile()
            } else {
                self.showProfileImageError(NSLocalizedString("An error occurred setting profile image", comment: ""))
                print("Error removing profile image: \(error.debugDescription)")
            }
        }
    }

    func removeUserProfileImage() {
        NCAPIController.sharedInstance().removeUserProfileImage(forAccount: account) { error in
            if error == nil {
                self.refreshUserProfile()
            } else {
                self.showProfileImageError(NSLocalizedString("An error occurred removing profile image", comment: ""))
                print("Error removing profile image: ", error.debugDescription)
            }
        }
    }

    func showProfileImageError(_ reason: String) {
        let errorDialog = UIAlertController(title: reason, message: nil, preferredStyle: .alert)
        let okAction = UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default, handler: nil)
        errorDialog.addAction(okAction)
        self.present(errorDialog, animated: true, completion: nil)
    }
}
