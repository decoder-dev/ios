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
    @Test("Server normalization preserves installation path case")
    func normalizedServer() {
        #expect(NCAuthorizationLink.normalizedServerURL(" HTTPS://EXAMPLE.COM:443/NextCloud///\n") == "https://example.com/NextCloud")
        #expect(NCAuthorizationLink.normalizedServerURL("example.com/NextCloud") == "https://example.com/NextCloud")
        #expect(NCAuthorizationLink.normalizedServerURL("http://localhost:8080/") == "http://localhost:8080")
    }

    @Test("Invalid server addresses cannot start login", arguments: [
        "", "https://", "ftp://example.com", "https://user:pass@example.com",
        "https://example.com?server=other", "https://example.com/#fragment", "https://exa mple.com"
    ])
    func invalidServer(value: String) {
        #expect(NCAuthorizationLink.normalizedServerURL(value) == nil)
    }

    @Test("Login hint survives URL encoding including literal plus")
    func loginHint() throws {
        let user = "ana+test@example.com & Иван"
        let url = try #require(NCAuthorizationLink.loginFlowURL(server: "https://example.com/NextCloud/", user: user))
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(components.path == "/NextCloud/index.php/login/flow")
        #expect(components.queryItems == [URLQueryItem(name: "user", value: user)])
        #expect(components.percentEncodedQuery?.contains("%2B") == true)
        #expect(NCAuthorizationLink.loginFlowURL(server: "https://example.com", user: nil)?.query == nil)
    }

    @Test("QR credentials split encoded delimiters before decoding")
    func qrCredentials() throws {
        let url = try #require(URL(string: "nc://login/user:ana%26user%3Atest&password:secret%2B%26%25&server:https%3A%2F%2Fexample.com%2FNextCloud"))
        let credentials = try #require(NCAuthorizationLink.loginCredentials(from: url))
        #expect(credentials.server == "https://example.com/NextCloud")
        #expect(credentials.user == "ana&user:test")
        #expect(credentials.token == "secret+&%")
    }

    @Test("One-time QR tokens are never accepted as browser callbacks")
    func oneTimeCredentials() throws {
        let url = try #require(URL(string: "nc://onetime-login/user:ana&password:token&server:https://example.com"))
        #expect(NCAuthorizationLink.loginCredentials(from: url) == nil)
        #expect(NCAuthorizationLink.loginCredentials(from: url, onetime: true)?.token == "token")
    }

    @Test("Malformed credential envelopes are rejected", arguments: [
        "nc://login/server:https://example.com&user:ana&user:token",
        "nc://login/server:ftp://example.com&user:ana&password:token",
        "nc://login/server:https://example.com&user:ana&password:token?extra=true",
        "nc://login/server:https://example.com&user:ana&password:token#fragment",
        "nc://other@login/server:https://example.com&user:ana&password:token",
        "nc://login:443/server:https://example.com&user:ana&password:token"
    ])
    func malformedCredentials(value: String) throws {
        let url = try #require(URL(string: value))
        #expect(NCAuthorizationLink.loginCredentials(from: url) == nil)
    }

}
