//
// SPDX-FileCopyrightText: 2020 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation

extension Notification.Name {
    static let NCAppStateHasChangedNotification = Notification.Name(rawValue: "NCAppStateHasChangedNotification")
    static let NCConnectionStateHasChangedNotification = Notification.Name(rawValue: "NCConnectionStateHasChangedNotification")
}

@objc extension NSNotification {
    public static let NCAppStateHasChangedNotification = Notification.Name.NCAppStateHasChangedNotification
    public static let NCConnectionStateHasChangedNotification = Notification.Name.NCConnectionStateHasChangedNotification
}

@objc enum AppState: Int {
    case unknown = 0
    case noServerProvided
    case missingUserProfile
    case missingServerCapabilities
    case missingSignalingConfiguration
    case ready
}

@objc public enum ConnectionState: Int {
    case unknown = 0
    case disconnected
    case connected
}

@objcMembers
class NCConnectionController: NSObject {

    static let shared = NCConnectionController()

    public var appState: AppState = .unknown
    public var connectionState: ConnectionState = .unknown
    private(set) var accountSetupFailed = false
    private var settingUpAccountId: String?

    override init() {
        super.init()

        self.checkAppState()

        NCNetworkReachability.shared.statusChangeHandler = { status in
            print("Reachability: \(status)")
            self.checkConnectionState()
        }
    }

    internal func notifyAppState() {
        // Use NSNumber for objc compatibility
        let dict = ["appState": NSNumber(value: self.appState.rawValue)]
        NotificationCenter.default.post(name: .NCAppStateHasChangedNotification, object: self, userInfo: dict)
    }

    internal func notifyConnectionState() {
        // Use NSNumber for objc compatibility
        let dict = ["connectionState": NSNumber(value: self.connectionState.rawValue)]
        NotificationCenter.default.post(name: .NCConnectionStateHasChangedNotification, object: self, userInfo: dict)
    }

    public func checkConnectionState() {
        if !NCNetworkReachability.shared.isReachable {
            self.connectionState = .disconnected
            self.notifyConnectionState()
        } else {
            let previousState = self.connectionState
            self.connectionState = .connected
            self.checkAppState()

            if previousState == .disconnected {
                self.notifyConnectionState()
            }
        }
    }

    public func checkAppState() {
        if TestEnvironment.shared.isSettingUpAccounts {
            return
        }

        if NCDatabaseManager.sharedInstance().numberOfAccounts() == 0 {
            settingUpAccountId = nil
            accountSetupFailed = false
            self.appState = .noServerProvided
            NCUserInterfaceController.sharedInstance().presentLoginViewController()
            self.notifyAppState()

            return
        }

        let activeAccount = NCDatabaseManager.sharedInstance().activeAccount()
        let accountId = activeAccount.accountId
        guard settingUpAccountId != accountId else { return }
        settingUpAccountId = nil
        accountSetupFailed = false

        guard NCKeyChainController.sharedInstance().token(forAccountId: accountId) != nil else {
            self.appState = .missingUserProfile
            accountSetupFailed = true
            self.notifyAppState()
            return
        }

        let signalingConfig = NCSettingsController.sharedInstance().signalingConfiguration(forAccountId: accountId)

        if activeAccount.user.isEmpty || activeAccount.userDisplayName.isEmpty {
            self.appState = .missingUserProfile
            settingUpAccountId = accountId
            self.notifyAppState()

            NCSettingsController.sharedInstance().getUserProfile(forAccountId: accountId) { error in
                self.finishAccountSetupStep(for: accountId, failed: error != nil)
            }
        } else if signalingConfig == nil {
            self.appState = .missingServerCapabilities
            settingUpAccountId = accountId
            self.notifyAppState()

            NCSettingsController.sharedInstance().getCapabilitiesForAccountId(accountId) { error in
                guard self.settingUpAccountId == accountId else { return }
                if error != nil {
                    self.finishAccountSetupStep(for: accountId, failed: true)
                    return
                }

                self.appState = .missingSignalingConfiguration
                self.notifyAppState()

                NCSettingsController.sharedInstance().updateSignalingConfiguration(forAccountId: accountId) { _, error in
                    self.finishAccountSetupStep(for: accountId, failed: error != nil)
                }
            }
        } else {
            // Fetch additional data asynchronously.
            // We set the app as ready, so we don’t need to wait for this to complete.
            NCSettingsController.sharedInstance().getUserGroupsAndTeams(forAccountId: activeAccount.accountId)
            self.appState = .ready
            self.notifyAppState()
        }
    }

    private func finishAccountSetupStep(for accountId: String, failed: Bool) {
        guard settingUpAccountId == accountId else { return }
        settingUpAccountId = nil
        guard NCDatabaseManager.sharedInstance().activeAccount().accountId == accountId else { return }

        if failed {
            accountSetupFailed = true
            self.notifyAppState()
        } else {
            self.checkAppState()
        }
    }

}
