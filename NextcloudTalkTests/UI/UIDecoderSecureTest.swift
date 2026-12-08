//
// SPDX-FileCopyrightText: 2026 DecoderSecure
// SPDX-License-Identifier: GPL-3.0-or-later
//

import XCTest

final class UIDecoderSecureTest: UITestCase {

    private let emptyUser = TestUser(username: "qa-empty", password: "qa-empty")

    func testEmptyStateAndStartChat() {
        let app = launchAndLogin(as: emptyUser)

        assertEmptyStateIsUsable(in: app)
        attachScreenshot("Empty conversations", in: app)
        waitForReady(object: app.buttons["EmptyConversationsStartChat"]).tap()
        XCTAssert(app.navigationBars["New conversation"].waitForExistence(timeout: TestConstants.timeoutShort))
        attachScreenshot("New conversation", in: app)
        waitForReady(object: app.buttons["Cancel"]).tap()
        XCTAssert(app.buttons["EmptyConversationsStartChat"].waitForExistence(timeout: TestConstants.timeoutShort))
    }

    func testEmptyStateWithAccessibilityTextSize() {
        let app = launchAndLogin(as: emptyUser, additionalArguments: [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXL"
        ])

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

        let results = app.tables["ConversationSearchResults"]
        waitForReady(object: results.cells.staticTexts[matchingRoom.name], timeout: TestConstants.timeoutLong)
        XCTAssertFalse(results.cells.staticTexts[hiddenRoom.name].exists)
        attachScreenshot("Conversation search", in: app)

        waitForEitherElementToExist(app.buttons["Close"], app.buttons["Cancel"], TestConstants.timeoutShort).tap()
    }

    func testQuickReactionSettingsKeepSelectionWhenDisabled() {
        let app = launchAndLogin()
        waitForReady(object: app.buttons["User profile and settings"]).tap()
        waitForReady(object: app.buttons["Settings"]).tap()

        let settings = app.navigationBars["Settings"]
        let quickReactionRow = app.staticTexts["Quick reaction"]
        app.scrollTo(quickReactionRow)
        waitForReady(object: quickReactionRow).tap()

        let enabled = app.switches["React with a double tap"]
        let toggleSwitch = app.switches.matching(identifier: "React with a double tap").firstMatch
        let heart = app.buttons["QuickReactionOption-❤️"]
        if enabled.value as? String != "1" {
            waitForReady(object: toggleSwitch).coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
        }
        waitForReady(object: heart).tap()
        XCTAssertTrue(heart.isSelected)
        waitForReady(object: toggleSwitch).coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
        let disabledPredicate = NSPredicate(format: "value == %@", "0")
        expectation(for: disabledPredicate, evaluatedWith: enabled)
        waitForExpectations(timeout: TestConstants.timeoutShort)
        app.buttons["QuickReactionOption-👍"].tap()
        XCTAssertTrue(heart.isSelected, "A disabled quick-reaction picker must keep the current emoji")
        waitForReady(object: app.navigationBars["Quick reaction"].buttons["Settings"]).tap()

        waitForReady(object: quickReactionRow).tap()
        waitForReady(object: toggleSwitch).coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
        XCTAssertTrue(heart.isSelected)
        waitForReady(object: app.buttons["QuickReactionOption-👍"]).tap()
        waitForReady(object: app.navigationBars["Quick reaction"].buttons["Settings"]).tap()
        waitForReady(object: settings.buttons["Cancel"]).tap()
    }

    func testProfileAndAppUpdates() {
        let app = launchAndLogin()
        waitForReady(object: app.buttons["User profile and settings"]).tap()
        waitForReady(object: app.buttons["Settings"]).tap()

        let profile = app.cells["UserProfileCellIdentifier"]
        waitForReady(object: profile).tap()
        let profileBar = app.navigationBars["Profile"]
        waitForReady(object: profileBar.buttons["Settings"])
        attachScreenshot("Profile", in: app)
        profileBar.buttons["Settings"].tap()

        let updates = app.staticTexts["App updates"]
        app.scrollTo(updates)
        waitForReady(object: updates).tap()
        XCTAssert(app.staticTexts["InstalledAppVersion"].waitForExistence(timeout: TestConstants.timeoutShort))
        XCTAssert(app.buttons["Check for updates"].waitForExistence(timeout: TestConstants.timeoutShort))
        attachScreenshot("App updates", in: app)
    }

    func testDiagnosticsInDarkMode() {
        let app = launchAndLogin()

        waitForReady(object: app.buttons["User profile and settings"]).tap()
        waitForReady(object: app.buttons["Settings"]).tap()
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
        XCTAssert(app.buttons["User profile and settings"].waitForExistence(timeout: TestConstants.timeoutShort))
    }

    private func attachScreenshot(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func assertEmptyStateIsUsable(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let emptyText = app.textViews.matching(NSPredicate(format: "value CONTAINS %@", "You are not part of any conversation")).firstMatch
        XCTAssert(emptyText.waitForExistence(timeout: TestConstants.timeoutLong), file: file, line: line)

        let startButton = app.buttons["EmptyConversationsStartChat"]
        XCTAssert(startButton.waitForExistence(timeout: TestConstants.timeoutShort), file: file, line: line)
        XCTAssert(startButton.isHittable, file: file, line: line)
        XCTAssertGreaterThanOrEqual(startButton.frame.height, 44, file: file, line: line)
        XCTAssert(app.windows.firstMatch.frame.contains(startButton.frame), file: file, line: line)
        let searchField = app.searchFields.firstMatch
        if searchField.exists && searchField.isHittable {
            XCTAssertFalse(startButton.frame.intersects(searchField.frame), "Start chat overlaps search", file: file, line: line)
        }
    }
}
