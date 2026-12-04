//
// SPDX-FileCopyrightText: 2024 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import UIKit

protocol AudioPlayerViewDelegate: AnyObject {

    func audioPlayerPlayButtonPressed()
    func audioPlayerPauseButtonPressed()
    func audioPlayerProgressChanged(progress: CGFloat)
}

class AudioPlayerView: UIView {

    @IBOutlet var contentView: UIView!
    @IBOutlet weak var playPauseButton: UIButton!
    @IBOutlet weak var slider: UISlider!
    @IBOutlet weak var durationLabel: UILabel!

    var isPlaying: Bool = false

    public weak var delegate: AudioPlayerViewDelegate?

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        commonInit()
    }

    override var intrinsicContentSize: CGSize {
        return CGSize(width: voiceMessageCellPlayerWidth, height: voiceMessageCellPlayerHeight)
    }

    func commonInit() {
        Bundle.main.loadNibNamed("AudioPlayerView", owner: self, options: nil)

        contentView.frame = self.bounds
        contentView.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        // Play/Pause button
        var playbackButton = UIButton.Configuration.filled()
        playbackButton.cornerStyle = .capsule
        playbackButton.baseBackgroundColor = NCAppBranding.backgroundColor()
        playbackButton.baseForegroundColor = NCAppBranding.elementColor()
        playPauseButton.configuration = playbackButton
        playPauseButton.addAction(for: .touchUpInside) { [unowned self] in
            if isPlaying {
                delegate?.audioPlayerPauseButtonPressed()
            } else {
                delegate?.audioPlayerPlayButtonPressed()
            }
        }

        // Slider
        let thumbImage = UIImage(systemName: "circle.fill")?
                    .withConfiguration(UIImage.SymbolConfiguration(pointSize: 12))
        slider.setThumbImage(thumbImage, for: .normal)
        slider.minimumTrackTintColor = NCAppBranding.elementColor()
        slider.maximumTrackTintColor = .tertiaryLabel
        slider.thumbTintColor = NCAppBranding.elementColor()
        slider.accessibilityLabel = NSLocalizedString("Playback position", comment: "Voice message audio slider")
        slider.semanticContentAttribute = .forceLeftToRight
        slider.addAction(for: .valueChanged) { [unowned self] in
            delegate?.audioPlayerProgressChanged(progress: CGFloat(slider.value))
        }

        self.addSubview(contentView)
        resetPlayer()
    }

    func setPlayerProgress(_ progress: CGFloat, isPlaying playing: Bool, maximumValue maxValue: CGFloat) {
        guard maxValue.isFinite, maxValue > 0 else {
            resetPlayer()
            return
        }
        let position = progress.isFinite ? min(max(0, progress), maxValue) : 0
        setPlayPauseButton(playing: playing)
        slider.isEnabled = true
        slider.maximumValue = Float(maxValue)
        slider.value = Float(position)
        setDurationLabel(progress: position, duration: maxValue)
        slider.setNeedsLayout()
    }

    func resetPlayer() {
        setPlayPauseButton(playing: false)
        slider.isEnabled = false
        slider.value = 0
        slider.maximumValue = 1
        hideDurationLabel()
        slider.setNeedsLayout()
    }

    func setPlayPauseButton(playing: Bool) {
        guard isPlaying != playing || playPauseButton.configuration?.image == nil else { return }
        isPlaying = playing

        playPauseButton.configuration?.image = UIImage(systemName: playing ? "pause.fill" : "play.fill")
        playPauseButton.accessibilityLabel = playing ? NSLocalizedString("Pause", comment: "") : NSLocalizedString("Play", comment: "")
    }

    func setDurationLabel(progress: CGFloat, duration: CGFloat) {
        let dateComponentsFormatter = DateComponentsFormatter()
        dateComponentsFormatter.allowedUnits = [.minute, .second]
        dateComponentsFormatter.zeroFormattingBehavior = []

        let progressTime = dateComponentsFormatter.string(from: TimeInterval(progress)) ?? "0:00"
        let durationTime = dateComponentsFormatter.string(from: TimeInterval(duration)) ?? "0:00"

        let font = UIFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        let playerTimeString = "\(progressTime)".withTextColor(.label).withFont(font)
        playerTimeString.append(" / \(durationTime)".withTextColor(.secondaryLabel).withFont(font))

        durationLabel.attributedText = playerTimeString
    }

    func hideDurationLabel() {
        durationLabel.text = ""
    }
}
