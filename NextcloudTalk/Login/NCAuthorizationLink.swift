//
// SPDX-FileCopyrightText: 2026 DecoderSecure
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation

/// Validates explicit website-to-app authorization links for DecoderSecure.
enum NCAuthorizationLink {
    static let scheme = "decodersecure"
    static let action = "authorize"
    static let universalHost = "202.49.176.64.sslip.io"
    static let universalPath = "/login"

    static func isAuthorizationURL(_ url: URL) -> Bool {
        if url.scheme == scheme {
            return url.host == action
        }

        guard url.scheme == "https",
              url.host == universalHost,
              url.path == universalPath,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.queryItems?.contains(where: { $0.name == "platform" && $0.value == "ios" }) == true else {
            return false
        }

        return true
    }
}
