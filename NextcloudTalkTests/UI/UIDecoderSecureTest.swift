//
// SPDX-FileCopyrightText: 2026 DecoderSecure
// SPDX-License-Identifier: GPL-3.0-or-later
//

import XCTest

final class UIDecoderSecureTest: UITestCase {

    func testEmptyStateAndStartChat() throws {
        try removeAllRooms()
        let app = launchAndLogin()

        assertEmptyStateIsUsable(in: app)
        attachScreenshot("Empty conversations", in: app)
        waitForReady(object: app.buttons["Start a new chat"]).tap()
        XCTAssert(app.navigationBars["New conversation"].waitForExistence(timeout: TestConstants.timeoutShort))
        attachScreenshot("New conversation", in: app)
        waitForReady(object: app.buttons["Cancel"]).tap()
        XCTAssert(app.buttons["Start a new chat"].waitForExistence(timeout: TestConstants.timeoutShort))
    }

    func testEmptyStateWithAccessibilityTextSize() throws {
        try removeAllRooms()
        let app = launchApp(with: [
            "-TestAccountServer", TestConstants.server,
            "-TestAccountUser", TestConstants.username,
            "-TestAccountPassword", TestConstants.password,
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXL"
        ])
        waitForReady(object: app.buttons["LoadedProfileButton"], timeout: TestConstants.timeoutLong)

        assertEmptyStateIsUsable(in: app)
        attachScreenshot("Empty conversations with accessibility text size", in: app)
    }

    func testConversationSearch() throws {
        let suffix = UUID().uuidString.prefix(8)
        let matchingRoom = try createRoom(named: "QA Search Match \(suffix)")
        let hiddenRoom = try createRoom(named: "QA Search Hidden \(suffix)")
        let app = launchAndLogin()

        let searchField = app.searchFields.firstMatch
        waitForReady(object: searchField).tap()
        app.typeText("QA Search Match \(suffix)")

        XCTAssert(app.tables.cells.staticTexts[matchingRoom.name].waitForExistence(timeout: TestConstants.timeoutLong))
        XCTAssertFalse(app.tables.cells.staticTexts[hiddenRoom.name].exists)
        attachScreenshot("Conversation search", in: app)

        let closeButton = app.buttons["close"]
        if closeButton.exists {
            closeButton.tap()
        } else {
            waitForReady(object: app.buttons["Cancel"]).tap()
        }
    }

    func testDiagnosticsInDarkMode() {
        let app = launchAndLogin()

        waitForReady(object: app.buttons["LoadedProfileButton"]).tap()
        let diagnosticsRow = app.staticTexts["Diagnostics"]
        app.scrollTo(diagnosticsRow)
        waitForReady(object: diagnosticsRow).tap()

        XCTAssert(app.navigationBars["Diagnostics"].waitForExistence(timeout: TestConstants.timeoutShort))
        let reachableRow = app.staticTexts["Reachable?"]
        app.scrollTo(reachableRow)
        XCTAssert(reachableRow.waitForExistence(timeout: TestConstants.timeoutLong))
        attachScreenshot("Diagnostics", in: app)

        waitForReady(object: app.navigationBars["Diagnostics"].buttons["Settings"]).tap()
        waitForReady(object: app.navigationBars["Settings"].buttons["Cancel"]).tap()
        XCTAssert(app.buttons["LoadedProfileButton"].waitForExistence(timeout: TestConstants.timeoutShort))
    }

    private func attachScreenshot(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func removeAllRooms() throws {
        for room in try UITestServer.rooms(for: .admin) {
            try UITestServer.deleteRoom(room)
        }
    }

    private func assertEmptyStateIsUsable(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let emptyText = app.descendants(matching: .any).labelContains("You are not part of any conversation")
        XCTAssert(emptyText.waitForExistence(timeout: TestConstants.timeoutLong), file: file, line: line)

        let startButton = app.buttons["Start a new chat"]
        XCTAssert(startButton.waitForExistence(timeout: TestConstants.timeoutShort), file: file, line: line)
        XCTAssert(startButton.isHittable, file: file, line: line)
        XCTAssertGreaterThanOrEqual(startButton.frame.height, 44, file: file, line: line)
        XCTAssert(app.windows.firstMatch.frame.contains(startButton.frame), file: file, line: line)
    }
}
