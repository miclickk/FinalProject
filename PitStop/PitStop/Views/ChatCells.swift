//
//  ChatCells.swift
//  PitStop
//
//  Created by Гостевой on 18.12.2026.
//

import UIKit

final class UserMessageCell: UITableViewCell {

    static let reuseID = "UserMessageCell"

    @IBOutlet private weak var bubbleView: UIView!
    @IBOutlet private weak var messageLabel: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        bubbleView.backgroundColor = Theme.accent
        bubbleView.layer.cornerRadius = 16
        bubbleView.layer.maskedCorners = [
            .layerMinXMinYCorner,
            .layerMaxXMinYCorner,
            .layerMinXMaxYCorner
        ]

        messageLabel.textColor = .white
        messageLabel.numberOfLines = 0
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        messageLabel.text = nil
    }

    func configure(text: String) {
        messageLabel.text = text
    }
}

final class AIMessageCell: UITableViewCell {

    static let reuseID = "AIMessageCell"

    @IBOutlet private weak var bubbleView: UIView!
    @IBOutlet private weak var messageLabel: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        bubbleView.backgroundColor = Theme.card
        bubbleView.layer.cornerRadius = 16
        bubbleView.layer.borderWidth = 1
        bubbleView.layer.borderColor = UIColor.systemPurple.withAlphaComponent(0.55).cgColor

        messageLabel.textColor = Theme.textPrimary
        messageLabel.numberOfLines = 0
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        messageLabel.text = nil
    }

    func configure(text: String) {
        messageLabel.text = text
    }
}
