//
// SPDX-FileCopyrightText: 2020 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation
import UIKit

enum AppAppearance: String, CaseIterable {
    case system, light, dark

    var title: String {
        switch self {
        case .system: return NSLocalizedString("Match system appearance", comment: "")
        case .light: return NSLocalizedString("Light appearance", comment: "")
        case .dark: return NSLocalizedString("Dark appearance", comment: "")
        }
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

public class NCUserDefaults: NSObject {

    private static let preferredCameraFlashModeKey = "ncPreferredCameraFlashMode"
    private static let backgroundBlurEnabledKey = "ncBackgroundBlurEnabled"
    private static let includeCallsInRecentsKey = "ncIncludeCallsInRecents"
    private static let preferredCallViewModeKey = "ncPreferredCallViewMode"
    private static let speakerViewStripeHiddenKey = "ncSpeakerViewStripeHidden"
    private static let quickReactionKey = "ncQuickReaction"
    private static let quickReactionEnabledKey = "ncQuickReactionEnabled"
    private static let appAppearanceKey = "ncAppAppearance"

    static var appAppearance: AppAppearance {
        get {
            let value = UserDefaults.standard.string(forKey: appAppearanceKey)
            return value.flatMap(AppAppearance.init(rawValue:)) ?? .dark
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: appAppearanceKey) }
    }

    static let defaultQuickReaction = "👍"

    static var quickReactionEmoji: String {
        get {
            return UserDefaults.standard.string(forKey: quickReactionKey) ?? defaultQuickReaction
        }
        set {
            guard newValue.isSingleEmoji else { return }
            UserDefaults.standard.set(newValue, forKey: quickReactionKey)
        }
    }

    static var quickReactionEnabled: Bool {
        get { UserDefaults.standard.object(forKey: quickReactionEnabledKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: quickReactionEnabledKey) }
    }

    static var quickReaction: String? {
        return quickReactionEnabled ? quickReactionEmoji : nil
    }

    public static func setPreferredCameraFlashMode(_ flashMode: Int) {
        UserDefaults.standard.set(flashMode, forKey: preferredCameraFlashModeKey)
    }

    public static func preferredCameraFlashMode() -> Int {
        return UserDefaults.standard.integer(forKey: preferredCameraFlashModeKey)
    }

    public static func setBackgroundBlurEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: backgroundBlurEnabledKey)
    }

    public static func backgroundBlurEnabled() -> Bool {
        return UserDefaults.standard.bool(forKey: backgroundBlurEnabledKey)
    }

    public static func setIncludeCallsInRecentsEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: includeCallsInRecentsKey)
    }

    public static func includeCallsInRecents() -> Bool {
        // Defaults to enabled, and persists that default on first read
        guard UserDefaults.standard.object(forKey: includeCallsInRecentsKey) != nil else {
            self.setIncludeCallsInRecentsEnabled(true)

            return true
        }

        return UserDefaults.standard.bool(forKey: includeCallsInRecentsKey)
    }

    public static func setPreferredCallViewMode(_ mode: String) {
        UserDefaults.standard.set(mode, forKey: preferredCallViewModeKey)
    }

    public static func preferredCallViewMode() -> String? {
        return UserDefaults.standard.string(forKey: preferredCallViewModeKey)
    }

    public static func setSpeakerViewStripeHidden(_ hidden: Bool) {
        UserDefaults.standard.set(hidden, forKey: speakerViewStripeHiddenKey)
    }

    public static func speakerViewStripeHidden() -> Bool {
        return UserDefaults.standard.bool(forKey: speakerViewStripeHiddenKey)
    }
}
