//
// SPDX-FileCopyrightText: 2026 DecoderSecure
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation
import Testing
@testable import NextcloudTalk

@Suite("DecoderSecure authorization links")
struct NCAuthorizationLinkTests {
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
