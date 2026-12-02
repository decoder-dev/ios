//
// SPDX-FileCopyrightText: 2026 DecoderSecure
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation
import Testing
@testable import NextcloudTalk

@Suite("DecoderSecure authorization links")
struct NCAuthorizationLinkTests {
    @Test("Login callback decodes credentials for either supported scheme", arguments: ["nc", "decodersecure"])
    func loginCallback(scheme: String) throws {
        let url = try #require(URL(string: "\(scheme)://login/server:https://example.com/nextcloud/index.php&user:ana%2Btest%40example.com&password:ab%26cd+12"))
        let credentials = try #require(NCAuthorizationLink.loginCredentials(from: url))
        #expect(credentials.user == "ana+test@example.com")
        #expect(credentials.token == "ab&cd 12")
    }

    @Test("Authorization links and incomplete callbacks cannot create accounts", arguments: [
        "decodersecure://authorize",
        "decodersecure://authorize/server:https://example.com&user:ana&password:token",
        "nc://login/server:https://example.com&user:ana",
        "nc://login/server:https://example.com&user:&password:token",
        "nc://login/server:https://example.com&user:ana&password:"
    ])
    func invalidLoginCallback(value: String) throws {
        let url = try #require(URL(string: value))
        #expect(NCAuthorizationLink.loginCredentials(from: url) == nil)
    }

    @Test("Custom scheme opens authorization")
    func customScheme() {
        #expect(NCAuthorizationLink.isAuthorizationURL(URL(string: "decodersecure://authorize")!))
    }

    @Test("Universal link opens authorization on the branded host")
    func universalLink() {
        #expect(NCAuthorizationLink.isAuthorizationURL(URL(string: "https://202.49.176.64.sslip.io/login?platform=ios")!))
    }

    @Test("Unrelated and untrusted links are rejected")
    func rejectedLinks() {
        let values = [
            "decodersecure://open-conversation",
            "https://202.49.176.64.sslip.io/login",
            "https://example.com/login?platform=ios",
            "http://202.49.176.64.sslip.io/login?platform=ios",
            "https://202.49.176.64.sslip.io/apps/registration?platform=ios"
        ]

        for value in values {
            #expect(!NCAuthorizationLink.isAuthorizationURL(URL(string: value)!))
        }
    }
}
