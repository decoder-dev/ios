//
// SPDX-FileCopyrightText: 2026 DecoderSecure contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import XCTest
@testable import NextcloudTalk

final class UnitRoomTableViewCellTest: XCTestCase {

    func testConversationRowUsesAccessiblePreviewAndUnreadCount() throws {
        let cell: RoomTableViewCell = .fromNib()
        cell.titleLabel.text = "Design team"
        cell.subtitleLabel.attributedText = NSAttributedString(string: "Alex: Updated the mockups")
        cell.dateLabel.text = "09:41"

        cell.setUnread(messages: 3, mentioned: false, groupMentioned: false)

        XCTAssertEqual(cell.accessibilityTraits, .button)
        XCTAssertEqual(cell.accessibilityLabel, "Design team, Alex: Updated the mockups, 09:41")
        XCTAssertTrue(cell.accessibilityValue?.contains("3") == true)
        XCTAssertEqual(cell.avatarView.constraints.first(where: { $0.firstAttribute == .width })?.constant, 52)
    }
}
