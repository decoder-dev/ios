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
            let isFixedTextHeight = (constraint.firstItem as? UIView) === textView && constraint.firstAttribute == .height
            let isTextPinnedToContainerBottom = (constraint.secondItem as? UIView) === textView &&
                constraint.secondAttribute == .bottom && (constraint.firstItem as? UIView) === view.placeholderView
            return constraint.isActive && (isFixedTextHeight || isTextPinnedToContainerBottom)
        }

        XCTAssertTrue(obsolete.isEmpty)
        XCTAssertFalse(textView.isScrollEnabled)
        XCTAssertTrue(view.placeholderView.constraints.contains { constraint in
            constraint.isActive && (constraint.firstItem as? UIView) === view.placeholderImage &&
                constraint.firstAttribute == .bottom && (constraint.secondItem as? UIView) === textView && constraint.secondAttribute == .top
        })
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

    func testCenteredActionStaysAboveBottomControls() throws {
        let view = PlaceholderView(frame: CGRect(x: 0, y: 0, width: 390, height: 550))
        view.centerContentInSafeArea()
        view.placeholderTextView.text = "You are not part of any conversation"
        view.setStartChatButtonVisible(true)
        let button = try XCTUnwrap(view.placeholderView.subviews.compactMap { $0 as? UIButton }.first)

        view.layoutIfNeeded()
        XCTAssertEqual(view.placeholderView.frame.midY, view.contentView.bounds.midY, accuracy: 1)

        let obscuredHeight: CGFloat = 220
        view.setBottomObstruction(obscuredHeight)
        view.contentView.layoutIfNeeded()

        let buttonFrame = button.convert(button.bounds, to: view.contentView)
        XCTAssertLessThanOrEqual(buttonFrame.maxY, view.contentView.bounds.maxY - obscuredHeight - 15)
        XCTAssertGreaterThanOrEqual(buttonFrame.height, 44)
    }
}
