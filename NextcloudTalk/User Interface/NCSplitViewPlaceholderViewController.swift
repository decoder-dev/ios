//
// SPDX-FileCopyrightText: 2022 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import UIKit

@objcMembers class NCSplitViewPlaceholderViewController: UIViewController {

    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var logoImage: UIImageView!

    override func viewDidLoad() {
        super.viewDidLoad()

        titleLabel.text = talkAppName
        subtitleLabel.text = NSLocalizedString("Join a conversation or start a new one", comment: "")
        subtitleLabel.textAlignment = .center
        logoImage.image = UIImage(named: "launchscreen")
        logoImage.contentMode = .scaleAspectFit
        logoImage.layer.cornerRadius = 20
        NSLayoutConstraint.activate([
            logoImage.widthAnchor.constraint(equalToConstant: 96),
            logoImage.heightAnchor.constraint(equalTo: logoImage.widthAnchor)
        ])

        adjustTheming()

        NotificationCenter.default.addObserver(self, selector: #selector(self.appStateChanged(notification:)), name: NSNotification.Name.NCAppStateHasChangedNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.serverCapabilitiesUpdated(notification:)), name: NSNotification.Name.NCServerCapabilitiesUpdated, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        let roomsTableViewController = NCUserInterfaceController.sharedInstance().roomsTableViewController
        roomsTableViewController?.removeRoomSelection()
    }

    func adjustTheming() {
        NCAppBranding.styleViewController(self)
    }

    func appStateChanged(notification: Notification) {
        adjustTheming()
    }

    func serverCapabilitiesUpdated(notification: Notification) {
        adjustTheming()
    }
}
