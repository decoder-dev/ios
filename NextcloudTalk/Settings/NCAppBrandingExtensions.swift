//
// SPDX-FileCopyrightText: 2025 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation
import SwiftUI

extension NCAppBranding {

    static func chatBubbleColor(isOwnMessage: Bool) -> UIColor {
        let light = NCUtils.colorFromHexString(isOwnMessage ? "#F1DDE3" : "#F0EBE5") ?? .secondarySystemBackground
        let dark = NCUtils.colorFromHexString(isOwnMessage ? "#462632" : "#231F26") ?? .secondarySystemBackground
        return getDynamicColor(light, withDarkMode: dark)
    }

    static func chatMetadataColor(isOwnMessage: Bool) -> UIColor {
        let light = NCUtils.colorFromHexString(isOwnMessage ? "#6D3A4C" : "#5D505A") ?? .secondaryLabel
        let dark = NCUtils.colorFromHexString(isOwnMessage ? "#E0BAC7" : "#C9BDCB") ?? .secondaryLabel
        return getDynamicColor(light, withDarkMode: dark)
    }

    @objc
    static func elementColorBackground() -> UIColor {
        var lightColor: UIColor
        var darkColor: UIColor

        if #available(iOS 18.0, *) {
            lightColor = NCAppBranding.elementColor().withProminence(.quaternary)
            darkColor = NCAppBranding.elementColor().withProminence(.secondary)
        } else {
            lightColor = NCAppBranding.elementColor().withAlphaComponent(0.1)
            darkColor = NCAppBranding.elementColor().withAlphaComponent(0.2)
        }

        return NCAppBranding.getDynamicColor(lightColor, withDarkMode: darkColor)
    }

    @objc
    static func userAgent() -> String {
        return "Mozilla/5.0 (iOS) Nextcloud-Talk v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] ?? "Unknown")"
    }

    @objc
    static func userAgentForLogin() -> String {
        let appDisplayName = Bundle.main.infoDictionary?["CFBundleDisplayName"] ?? "Unknown app"
        let deviceName = UIDevice.current.name

        return "\(deviceName) (\(appDisplayName))"
    }

}
