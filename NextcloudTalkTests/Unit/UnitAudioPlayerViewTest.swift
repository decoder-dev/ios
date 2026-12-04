//
// SPDX-FileCopyrightText: 2026 DecoderSecure
// SPDX-License-Identifier: GPL-3.0-or-later
//

import XCTest
@testable import NextcloudTalk

final class UnitAudioPlayerViewTest: XCTestCase {
    @MainActor
    func testSwitchingVoiceMessagesSetsSeekRangeBeforePlaybackPosition() {
        let player = AudioPlayerView(frame: .zero)
        player.setPlayerProgress(24, isPlaying: true, maximumValue: 30)
        XCTAssertEqual(player.slider.value, 24)

        player.resetPlayer()
        XCTAssertFalse(player.slider.isEnabled)
        XCTAssertEqual(player.slider.value, 0)

        player.setPlayerProgress(1.5, isPlaying: false, maximumValue: 2)
        XCTAssertEqual(player.slider.maximumValue, 2)
        XCTAssertEqual(player.slider.value, 1.5)
    }
}
