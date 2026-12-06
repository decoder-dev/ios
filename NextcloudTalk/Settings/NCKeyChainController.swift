//
// SPDX-FileCopyrightText: 2020 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation
import CommonCrypto
import UICKeyChainStore

let kNCNormalPushTokenKey = "ncNormalPushToken"
let kNCPushKitTokenKey = "ncPushKitToken"

class NCKeyChainController: NSObject {

    private static let tokenKey = "ncToken"
    private static let pushNotificationPublicKey = "ncPNPublicKey"
    private static let pushNotificationPrivateKey = "ncPNPrivateKey"

    private static let shared = NCKeyChainController()

    static func sharedInstance() -> NCKeyChainController {
        return shared
    }

    private let keychain = UICKeyChainStore(service: bundleIdentifier, accessGroup: groupIdentifier)
    private let appKeychain = UICKeyChainStore(service: bundleIdentifier)

    func setToken(_ token: String, forAccountId accountId: String) -> Bool {
        let key = "\(Self.tokenKey)-\(accountId)"
        // Re-signed builds may lack the shared app-group entitlement. The app can still use its own keychain.
        return keychain.setString(token, forKey: key) || appKeychain.setString(token, forKey: key)
    }

    func token(forAccountId accountId: String) -> String? {
        let key = "\(Self.tokenKey)-\(accountId)"
        return keychain.string(forKey: key) ?? appKeychain.string(forKey: key)
    }

    func storePushNotificationKeyPair(_ keyPair: NCPushNotificationKeyPair, forAccountId accountId: String) -> Bool {
        let publicKey = "\(Self.pushNotificationPublicKey)-\(accountId)"
        let privateKey = "\(Self.pushNotificationPrivateKey)-\(accountId)"
        guard keychain.setData(keyPair.publicKey, forKey: publicKey), keychain.setData(keyPair.privateKey, forKey: privateKey) else {
            keychain.removeItem(forKey: publicKey)
            keychain.removeItem(forKey: privateKey)
            return false
        }
        return true
    }

    func pushNotificationPublicKey(forAccountId accountId: String) -> Data? {
        return keychain.data(forKey: "\(NCKeyChainController.pushNotificationPublicKey)-\(accountId)")
    }

    func pushNotificationPrivateKey(forAccountId accountId: String) -> Data? {
        return keychain.data(forKey: "\(NCKeyChainController.pushNotificationPrivateKey)-\(accountId)")
    }

    func pushTokenSHA512(_ token: String) -> String {
        return sha512(token)
    }

    func storePushTokens(normal: String, voIP: String?) -> Bool {
        guard keychain.setString(normal, forKey: kNCNormalPushTokenKey) else { return false }
        guard let voIP else { return true }
        return keychain.setString(voIP, forKey: kNCPushKitTokenKey)
    }

    func removeVoIPPushToken() {
        keychain.removeItem(forKey: kNCPushKitTokenKey)
    }

    func combinedPushToken() -> String? {
        guard let normalPushToken = keychain.string(forKey: kNCNormalPushTokenKey),
              !normalPushToken.isEmpty
        else { return nil }

        if NCUtils.isiOSAppOnMac() {
            // As CallKit is not supported on MacOS, we only supply the
            // normal push token, to generate local notifications for calls
            return normalPushToken
        }

        guard let pushKitToken = keychain.string(forKey: kNCPushKitTokenKey), !pushKitToken.isEmpty else { return nil }
        return "\(normalPushToken) \(pushKitToken)"
    }

    func removeAllItems() {
        UICKeyChainStore.removeAllItems(forService: bundleIdentifier, accessGroup: groupIdentifier)
        appKeychain.removeAllItems()
    }

    private func sha512(_ string: String) -> String {
        let data = Data(string.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA512_DIGEST_LENGTH))
        data.withUnsafeBytes {
            _ = CC_SHA512($0.baseAddress, CC_LONG(data.count), &digest)
        }

        return digest.map { String(format: "%02hhx", $0) }.joined()
    }
}
