//
// SPDX-FileCopyrightText: 2023 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation
import XCTest

extension XCTestCase {

    @discardableResult
    func waitForReady(object: XCUIElement, timeout: Double = TestConstants.timeoutShort) -> XCUIElement {
        let enabledPredicate = NSPredicate(format: "exists == true AND enabled == true AND hittable == true")
        expectation(for: enabledPredicate, evaluatedWith: object, handler: nil)
        waitForExpectations(timeout: timeout, handler: nil)

        return object
    }

    @discardableResult
    func waitForCount(query: XCUIElementQuery, count: Int, timeout: Double = TestConstants.timeoutShort) -> XCUIElementQuery {
        let enabledPredicate = NSPredicate(format: "count == %d", count)
        expectation(for: enabledPredicate, evaluatedWith: query, handler: nil)
        waitForExpectations(timeout: timeout, handler: nil)

        return query
    }

    // Based on https://stackoverflow.com/a/47947315
    @discardableResult
    func waitForEitherElementToExist(_ elementA: XCUIElement, _ elementB: XCUIElement, _ timeout: TimeInterval) -> XCUIElement {
        let startTime = NSDate.timeIntervalSinceReferenceDate
        while NSDate.timeIntervalSinceReferenceDate - startTime <= timeout {
            if elementA.exists && elementA.isHittable {
                return elementA
            }
            if elementB.exists && elementB.isHittable {
                return elementB
            }
            usleep(200_000)
        }

        XCTFail("Timed out waiting for either element to become hittable.")
        return elementA
    }

    @discardableResult
    func launchApp(with arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()

        app.launchArguments += ["-AppleLanguages", "(en-US)"]
        app.launchArguments += ["-AppleLocale", "\"en-US\""]
        app.launchArguments += ["-TestEnvironment"]
        app.launchArguments += arguments
        app.launch()

        return app
    }

    // Starts with only the test account configured, independent of what previous tests left behind
    @discardableResult
    func launchAndLogin(as user: TestUser = .admin, additionalArguments: [String] = []) -> XCUIApplication {
        let app = launchApp(with: [
            "-TestAccountServer", TestConstants.server,
            "-TestAccountUser", user.username,
            "-TestAccountPassword", user.password
        ] + additionalArguments)

        // When the account switcher gets enabled, we have atleast 1 account in the app and are online
        waitForReady(object: app.buttons["User profile and settings"], timeout: TestConstants.timeoutLong)

        return app
    }

    func createConversation(for app: XCUIApplication, with newConversationName: String) {
        waitForReady(object: app.buttons["Create or join a conversation"]).tap()
        waitForReady(object: app.tables.cells.staticTexts["Create a new conversation"]).tap()

        let newConversationNavBar = app.navigationBars["New conversation"]
        XCTAssert(newConversationNavBar.waitForExistence(timeout: TestConstants.timeoutShort))
        app.typeText(newConversationName)

        waitForReady(object: newConversationNavBar.buttons["Create"]).tap()
    }
}
