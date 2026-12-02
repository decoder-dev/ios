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

    static func loginCredentials(from url: URL) -> (user: String, token: String)? {
        guard url.scheme == "nc" || url.scheme == scheme,
              url.host == "login",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.percentEncodedPath.hasPrefix("/server:"),
              components.query == nil, components.fragment == nil else {
            return nil
        }

        let fields = components.percentEncodedPath.split(separator: "&", omittingEmptySubsequences: false)
        guard fields.count == 3, fields[0].count > "/server:".count,
              let user = decodeLoginField(fields[1], prefix: "user:"),
              let token = decodeLoginField(fields[2], prefix: "password:") else {
            return nil
        }

        return (user, token)
    }

    private static func decodeLoginField(_ field: Substring, prefix: String) -> String? {
        guard field.hasPrefix(prefix),
              let value = field.dropFirst(prefix.count).replacingOccurrences(of: "+", with: " ").removingPercentEncoding,
              !value.isEmpty else {
            return nil
        }

        return value
    }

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
