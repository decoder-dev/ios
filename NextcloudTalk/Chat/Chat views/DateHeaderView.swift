//
// SPDX-FileCopyrightText: 2025 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import UIKit

protocol DateHeaderViewDelegate: AnyObject {
    func dateHeaderViewTapped(inSection section: Int)
}

class DateHeaderView: UITableViewHeaderFooterView {

    static let reuseIdentifier = "DateHeaderView"

    static let maxHeight: CGFloat = 60
    static let horizontalPadding: CGFloat = 32
    static let verticalPadding: CGFloat = 10
    static let labelFont: UIFont = UIFont.preferredFont(for: .footnote, weight: .semibold)

    public var section: Int = 0
    public weak var delegate: DateHeaderViewDelegate?

    public let titleLabel = PaddedLabel()

    private let labelBackgroundView = UIView()

    override init(reuseIdentifier: String?) {
        super.init(reuseIdentifier: reuseIdentifier)
        setupView()
        setupConstraints()
        setupGesture()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
        setupConstraints()
        setupGesture()
    }

    private func setupView() {
        backgroundConfiguration = .clear()

        titleLabel.textAlignment = .center
        titleLabel.font = DateHeaderView.labelFont
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textColor = .label

        labelBackgroundView.clipsToBounds = true
        labelBackgroundView.backgroundColor = NCAppBranding.surfaceColor()

        addSubview(labelBackgroundView)
        addSubview(titleLabel)

        labelBackgroundView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        labelBackgroundView.layer.cornerRadius = labelBackgroundView.bounds.height / 2
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: DateHeaderView.verticalPadding / 2),
            titleLabel.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -DateHeaderView.verticalPadding / 2),
            titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor),

            titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.leadingAnchor, constant: DateHeaderView.horizontalPadding / 2),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.trailingAnchor, constant: -DateHeaderView.horizontalPadding / 2),
            titleLabel.centerXAnchor.constraint(equalTo: safeAreaLayoutGuide.centerXAnchor),

            labelBackgroundView.topAnchor.constraint(equalTo: titleLabel.topAnchor),
            labelBackgroundView.bottomAnchor.constraint(equalTo: titleLabel.bottomAnchor),
            labelBackgroundView.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            labelBackgroundView.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),

            heightAnchor.constraint(lessThanOrEqualToConstant: DateHeaderView.maxHeight)
        ])
    }

    private func setupGesture() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(headerTapped))
        self.addGestureRecognizer(tap)
    }

    @objc private func headerTapped() {
        delegate?.dateHeaderViewTapped(inSection: section)
    }

    static func height(for text: String, fittingWidth width: CGFloat) -> CGFloat {
        let maxLabelWidth = width - horizontalPadding
        let constraintRect = CGSize(width: maxLabelWidth, height: .greatestFiniteMagnitude)

        let boundingRect = text.boundingRect(
            with: constraintRect,
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: labelFont],
            context: nil
        )

        let labelHeight = ceil(boundingRect.height)
        let labelVerticalInsets = PaddedLabel.textInsets.top + PaddedLabel.textInsets.bottom
        let totalHeight = labelHeight + labelVerticalInsets + verticalPadding

        return min(totalHeight, maxHeight)
    }
}
