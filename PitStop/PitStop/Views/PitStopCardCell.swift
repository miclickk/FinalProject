//
//  PitStopCardCell.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import UIKit
import CoreLocation
import Kingfisher

// класс ячейки, сама верстка и констрейнты лежат внутри prototype cell в сториборде
final class PitStopCardCell: UITableViewCell {

    static let reuseID = "PitStopCardCell"

    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var iconBox: UIView!
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var rightLabel: UILabel!

    // вызывается один раз когда ячейка загрузилась из сториборда
    override func awakeFromNib() {
        super.awakeFromNib()
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        Theme.styleCard(cardView, radius: 14)
        iconBox.backgroundColor = Theme.cardLight
        iconBox.layer.cornerRadius = 10
        iconBox.clipsToBounds = true
        iconImageView.tintColor = Theme.accent

        titleLabel.textColor = Theme.textPrimary
        subtitleLabel.textColor = Theme.textSecondary
        rightLabel.textColor = Theme.textPrimary
    }

    // сбрасываю состояние ячейки перед переиспользованием
    override func prepareForReuse() {
        super.prepareForReuse()
        iconImageView.kf.cancelDownloadTask()
        iconImageView.image = nil
        iconImageView.tintColor = Theme.accent
        iconBox.backgroundColor = Theme.cardLight
        subtitleLabel.textColor = Theme.textSecondary
        rightLabel.textColor = Theme.textPrimary
    }

    // заполняю ячейку расходником из каталога и гружу фотку через kingfisher
    func configure(with item: Consumable, activeVehicleShortName: String) {
        iconBox.backgroundColor = Theme.cardLight
        iconImageView.tintColor = Theme.accent
        rightLabel.textColor = Theme.textPrimary

        titleLabel.text = item.name
        rightLabel.text = item.formattedPrice

        if item.fits(vehicleShortName: activeVehicleShortName) {
            subtitleLabel.text = "Fits \(activeVehicleShortName) • \(item.stockText)"
            subtitleLabel.textColor = Theme.green
        } else {
            subtitleLabel.text = "\(item.brand) • \(item.stockText)"
            subtitleLabel.textColor = Theme.textSecondary
        }

        // если картинки на гитхабе пока нет, показываю системную иконку по категории
        let fallback = UIImage(systemName: symbolName(for: item.category))
        if let url = URL(string: item.imageURL) {
            iconImageView.kf.setImage(with: url, placeholder: fallback)
        } else {
            iconImageView.image = fallback
        }
    }

    // заполняю ту же самую ячейку автомойкой или сто из 2гис
    func configure(with place: Place, userLocation: CLLocation? = nil) {
        iconImageView.kf.cancelDownloadTask()

        titleLabel.text = place.name
        subtitleLabel.text = place.cardSubtitle(from: userLocation)

        if let status = place.todayScheduleStatus, status.isOpen {
            subtitleLabel.textColor = Theme.green
        } else {
            subtitleLabel.textColor = Theme.textSecondary
        }

        let iconTint: UIColor = place.isCarWash ? .systemCyan : Theme.accent
        iconImageView.image = UIImage(systemName: place.iconName)
        iconImageView.tintColor = iconTint
        iconBox.backgroundColor = iconTint.withAlphaComponent(0.16)

        if place.hasRating {
            rightLabel.text = place.ratingText
            rightLabel.textColor = .systemYellow
        } else {
            rightLabel.text = place.distanceText(from: userLocation) ?? "2GIS"
            rightLabel.textColor = Theme.textSecondary
        }
    }

    private func symbolName(for category: String) -> String {
        switch category {
        case "Motor Oil": return "drop.fill"
        case "Filters": return "line.3.horizontal.decrease.circle.fill"
        case "Antifreeze": return "snowflake"
        case "Batteries": return "battery.100.bolt"
        case "Brakes": return "circle.circle.fill"
        default: return "wrench.fill"
        }
    }
}
