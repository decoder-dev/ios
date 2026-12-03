//
// SPDX-FileCopyrightText: 2026 DecoderSecure
// SPDX-License-Identifier: GPL-3.0-or-later
//

import XCTest
@testable import NextcloudTalk

final class UnitPlaceholderViewTest: XCTestCase {

    func testActionButtonDoesNotKeepObsoleteTextConstraints() {
        let view = PlaceholderView(frame: CGRect(x: 0, y: 0, width: 350, height: 350))
        let textView = view.placeholderTextView!
        let obsolete = view.placeholderView.constraints.filter { constraint in
            let involvesText = (constraint.firstItem as? UIView) === textView ||
                (constraint.secondItem as? UIView) === textView
            return involvesText && constraint.isActive &&
                (constraint.firstAttribute == .height || constraint.firstAttribute == .bottom || constraint.secondAttribute == .bottom)
        }

        XCTAssertTrue(obsolete.isEmpty)
        XCTAssertFalse(textView.isScrollEnabled)
    }

    func testActionButtonCanReturnAfterErrorState() throws {
        let view = PlaceholderView()
        let button = try XCTUnwrap(view.placeholderView.subviews.compactMap { $0 as? UIButton }.first)

        view.showError(message: "Offline")
        XCTAssertTrue(button.isHidden)

        view.isErrorState = false
        view.setStartChatButtonVisible(true)
        XCTAssertFalse(button.isHidden)
    }
}
