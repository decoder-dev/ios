//
// SPDX-FileCopyrightText: 2026 DecoderSecure
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation

/// Validates website-to-app authorization links and Nextcloud login credentials.
enum NCAuthorizationLink {
    static let scheme = "decodersecure"
    static let action = "authorize"
    static let universalHost = "202.49.176.64.sslip.io"
    static let universalPath = "/login"

    struct Credentials {
        let server: String
        let user: String
        let token: String
    }

    /// Preserve case-sensitive installation paths while canonicalizing the origin.
    static func normalizedServerURL(_ value: String) -> String? {
        var address = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.isEmpty, address.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
            return nil
        }

        if !address.contains("://") {
            address = "https://" + address
        }

        guard var components = URLComponents(string: address),
              let protocolName = components.scheme?.lowercased(),
              ["http", "https"].contains(protocolName),
              let host = components.host, !host.isEmpty,
              components.user == nil, components.password == nil,
              components.query == nil, components.fragment == nil else {
            return nil
        }

        if let port = components.port, !(1...65535).contains(port) {
            return nil
        }

        components.scheme = protocolName
        components.host = host.lowercased()
        if (protocolName == "https" && components.port == 443) || (protocolName == "http" && components.port == 80) {
            components.port = nil
        }
        while components.percentEncodedPath.hasSuffix("/") {
            components.percentEncodedPath.removeLast()
        }

        return components.url?.absoluteString
    }

    static func loginFlowURL(server: String, user: String?) -> URL? {
        guard let server = normalizedServerURL(server),
              var components = URLComponents(string: server + "/index.php/login/flow") else {
            return nil
        }

        if let user {
            components.queryItems = [URLQueryItem(name: "user", value: user)]
            // PHP treats a literal plus in a query string as a space.
            components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        }

        return components.url
    }

    static func loginCredentials(from url: URL, onetime: Bool = false) -> Credentials? {
        guard url.scheme == "nc" || (!onetime && url.scheme == scheme),
              url.host == (onetime ? "onetime-login" : "login"),
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.user == nil, components.password == nil, components.port == nil,
              components.query == nil, components.fragment == nil,
              components.percentEncodedPath.hasPrefix("/") else {
            return nil
        }

        // QR codes use user/password/server order; browser callbacks use server/user/password.
        let fields = components.percentEncodedPath.dropFirst().split(separator: "&", omittingEmptySubsequences: false)
        guard fields.count == 3 else { return nil }

        var values: [String: String] = [:]
        for field in fields {
            guard let separator = field.firstIndex(of: ":") else { return nil }
            let key = String(field[..<separator])
            guard ["server", "user", "password"].contains(key), values[key] == nil,
                  let value = field[field.index(after: separator)...]
                    .replacingOccurrences(of: "+", with: " ").removingPercentEncoding,
                  !value.isEmpty else {
                return nil
            }
            values[key] = value
        }

        guard let address = values["server"], let server = normalizedServerURL(address),
              let user = values["user"], let token = values["password"] else {
            return nil
        }

        return Credentials(server: server, user: user, token: token)
    }

    static func isAuthorizationURL(_ url: URL) -> Bool {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.user == nil, components.password == nil, components.port == nil,
              components.fragment == nil else {
            return false
        }

        if url.scheme == scheme {
            return url.host == action && (url.path.isEmpty || url.path == "/") && components.query == nil
        }

        return url.scheme == "https" && url.host == universalHost && url.path == universalPath
            && components.queryItems?.contains(where: { $0.name == "platform" && $0.value == "ios" }) == true
    }
}
