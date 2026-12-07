//
// SPDX-FileCopyrightText: 2025 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import XCTest

final class UICallTest: UITestCase {

    func testCallView() throws {
        let room = try createRoom(named: uniqueName("CallTest"))

        let app = launchAndLogin()
        openConversation(room, in: app)

        // Start a call
        let chatNavBar = app.navigationBars["NextcloudTalk.ChatView"]
        let callOptionsButton = chatNavBar.buttons["Call options"]
        waitForReady(object: callOptionsButton).tap()

        let cancelCallStart = app.buttons["Cancel call start"]
        waitForReady(object: cancelCallStart)
        let callOptionsScreenshot = XCTAttachment(screenshot: app.screenshot())
        callOptionsScreenshot.name = "Voice and video call options"
        callOptionsScreenshot.lifetime = .keepAlways
        add(callOptionsScreenshot)
        cancelCallStart.tap()
        XCTAssertTrue(cancelCallStart.waitForNonExistence(timeout: TestConstants.timeoutShort))
        waitForReady(object: callOptionsButton)
        XCTAssertFalse(app.buttons["Hang up"].exists, "Cancelling call setup must leave the conversation without starting a call")
        XCTAssertFalse(try UITestServer.hasActiveCall(in: room))

        waitForReady(object: callOptionsButton).tap()

        waitForReady(object: app.buttons["Video call"]).tap()

        let hangupCallButton = app.buttons["Hang up"]
        if !hangupCallButton.waitForExistence(timeout: TestConstants.timeoutShort) {
            let failureScreenshot = XCTAttachment(screenshot: app.screenshot())
            failureScreenshot.name = "Screen after choosing video call"
            failureScreenshot.lifetime = .keepAlways
            add(failureScreenshot)
            XCTFail("The video call did not appear. Application UI: \(app.debugDescription)")
            return
        }
        waitForReady(object: hangupCallButton)
        XCTAssertTrue(try waitForServer { try UITestServer.hasActiveCall(in: room) })
        let waitingStatus = app.staticTexts["callWaitingStatus"]
        let waitingForParticipants = NSPredicate(format: "exists == true AND label == %@", "Waiting for others to join call …")
        expectation(for: waitingForParticipants, evaluatedWith: waitingStatus)
        waitForExpectations(timeout: TestConstants.timeoutShort)
        XCTAssertGreaterThanOrEqual(app.buttons["Microphone"].frame.height, 44)
        XCTAssertGreaterThanOrEqual(hangupCallButton.frame.height, 52)

        let waitingScreen = XCTAttachment(screenshot: app.screenshot())
        waitingScreen.name = "Video call waiting screen"
        waitingScreen.lifetime = .keepAlways
        add(waitingScreen)

        let moreMenuButton = app.buttons["moreMenuButton"]
        XCTAssert(moreMenuButton.waitForExistence(timeout: TestConstants.timeoutShort))

        // Try to enable background blur
        moreMenuButton.tap()
        let enableBlur = app.buttons["Enable blur"]
        XCTAssert(enableBlur.waitForExistence(timeout: TestConstants.timeoutShort))
        enableBlur.tap()

#if !targetEnvironment(simulator)
        // Try to disable background blur again
        moreMenuButton.tap()
        let disableBlur = app.buttons["Disable blur"]
        XCTAssert(disableBlur.waitForExistence(timeout: TestConstants.timeoutShort))
        disableBlur.tap()

        // Check if we are back at enable blur and tap it to close the menu
        moreMenuButton.tap()
        XCTAssert(enableBlur.waitForExistence(timeout: TestConstants.timeoutShort))
        enableBlur.tap()
#endif

        // Open chat
        let toggleChatButton = app.buttons["toggleChatButton"]
        XCTAssert(toggleChatButton.waitForExistence(timeout: TestConstants.timeoutShort))
        toggleChatButton.tap()

        // Close chat again
        let closeButton = app.buttons["closeChatButton"]
        XCTAssert(closeButton.waitForExistence(timeout: TestConstants.timeoutShort))
        closeButton.tap()

        // Hangup the call
        hangupCallButton.tap()
        XCTAssertTrue(try waitForServer { try !UITestServer.hasActiveCall(in: room) })

        // A voice only call is set up and torn down differently, so start and end one as well
        waitForReady(object: callOptionsButton).tap()
        waitForReady(object: app.buttons["Voice only call"]).tap()
        waitForReady(object: hangupCallButton).tap()
        XCTAssertTrue(try waitForServer { try !UITestServer.hasActiveCall(in: room) })

        // Go back to the main view controller
        XCTAssert(callOptionsButton.waitForExistence(timeout: TestConstants.timeoutShort))
        chatNavBar.buttons["Conversations"].tap()
    }
}
