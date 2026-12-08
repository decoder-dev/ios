//
// SPDX-FileCopyrightText: 2026 DecoderSecure contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import XCTest
@testable import NextcloudTalk

final class UnitDecoderSecureVersionTest: XCTestCase {
    func testComparesReleaseBuildsNumerically() throws {
        let installed = try XCTUnwrap(DecoderSecureVersion(version: "25.1.0", build: "4"))
        let published = try XCTUnwrap(DecoderSecureVersion(releaseTag: "v25.1.0-decodersecure.10"))
        let previousVersion = try XCTUnwrap(DecoderSecureVersion(releaseTag: "v25.0.9-decodersecure.99"))
        XCTAssertLessThan(installed, published)
        XCTAssertLessThan(previousVersion, installed)
        XCTAssertEqual(DecoderSecureVersion(releaseTag: "v25.1.0-decodersecure.4"), installed)
    }

    func testIgnoresUnrelatedAndMalformedTags() {
        XCTAssertNil(DecoderSecureVersion(releaseTag: "v25.1.0"))
        XCTAssertNil(DecoderSecureVersion(releaseTag: "v25.1.0-decodersecure.4-beta"))
        XCTAssertNil(DecoderSecureVersion(releaseTag: "v25.1-decodersecure.4"))
    }
}
