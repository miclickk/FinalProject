//
//  DetailViewController.swift
//  PitStop
//
//  Created by Гостевой on 18.12.2026.
//

import UIKit
import CoreLocation
import Kingfisher

// один экран открывает либо запчасть, либо точку из 2гис
enum DetailItem {
    case part(Consumable)
    case place(Place, userLocation: CLLocation?)
}

final class DetailViewController: UIViewController {

    var item: DetailItem?

    // MARK: - IBOutlets

    @IBOutlet private weak var heroCardView: UIView!
    @IBOutlet private weak var heroImageView: UIImageView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var badgeLabel: UILabel!

    @IBOutlet private weak var sectionTitleLabel: UILabel!
    @IBOutlet private weak var specsCardView: UIView!

    @IBOutlet private weak var spec1TitleLabel: UILabel!
    @IBOutlet private weak var spec1ValueLabel: UILabel!
    @IBOutlet private weak var spec2TitleLabel: UILabel!
    @IBOutlet private weak var spec2ValueLabel: UILabel!
    @IBOutlet private weak var spec3TitleLabel: UILabel!
    @IBOutlet private weak var spec3ValueLabel: UILabel!
    @IBOutlet private weak var spec4TitleLabel: UILabel!
    @IBOutlet private weak var spec4ValueLabel: UILabel!

    @IBOutlet private weak var primaryButton: UIButton!
    @IBOutlet private weak var secondaryButton: UIButton!

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        configureContent()
    }

    // MARK: - Setup

    private func setupUI() {
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = Theme.background

        Theme.styleCard(heroCardView, radius: 16)
        heroCardView.clipsToBounds = true
        heroImageView.backgroundColor = Theme.cardLight
        heroImageView.clipsToBounds = true

        titleLabel.textColor = Theme.textPrimary
        subtitleLabel.textColor = Theme.textSecondary
        sectionTitleLabel.textColor = Theme.textPrimary

        Theme.styleCard(specsCardView, radius: 16)

        [spec1TitleLabel, spec2TitleLabel, spec3TitleLabel, spec4TitleLabel].forEach {
            $0?.textColor = Theme.textSecondary
        }
        [spec1ValueLabel, spec2ValueLabel, spec3ValueLabel, spec4ValueLabel].forEach {
            $0?.textColor = Theme.textPrimary
        }

        [primaryButton, secondaryButton].forEach { button in
            button?.layer.cornerRadius = 12
            button?.setTitleColor(.white, for: .normal)
            button?.tintColor = .white
            button?.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        }

        // тап по картинке карты открывает точку в 2гис
        let tap = UITapGestureRecognizer(target: self, action: #selector(heroImageTapped))
        heroImageView.isUserInteractionEnabled = true
        heroImageView.addGestureRecognizer(tap)
    }

    // MARK: - Configuration

    private func configureContent() {
        guard let item = item else { return }

        switch item {
        case .part(let consumable):
            configurePart(consumable)
        case .place(let place, let userLocation):
            configurePlace(place, userLocation: userLocation)
        }
    }

    private func configurePart(_ consumable: Consumable) {
        let activeCar = GarageStorage.shared.activeVehicle

        heroImageView.contentMode = .scaleAspectFit
        heroImageView.tintColor = Theme.accent

        let fallback = UIImage(systemName: consumable.iconName)
        if let url = URL(string: consumable.imageURL) {
            heroImageView.kf.setImage(with: url, placeholder: fallback)
        } else {
            heroImageView.image = fallback
        }

        titleLabel.text = consumable.name
        subtitleLabel.text = "\(consumable.brand) • \(consumable.category)"

        if consumable.fits(vehicleShortName: activeCar.shortName) {
            badgeLabel.text = "✓ Fits \(activeCar.shortName)"
            badgeLabel.textColor = Theme.green
        } else {
            badgeLabel.text = consumable.stockText
            badgeLabel.textColor = Theme.textSecondary
        }

        sectionTitleLabel.text = "Specifications"
        setSpecs(
            ("Category", consumable.category),
            ("Brand", consumable.brand),
            ("Price", consumable.formattedPrice),
            ("Availability", consumable.stockText)
        )

        // для запчасти оставляю одну кнопку поиска на kaspi
        primaryButton.setTitle("Find on Kaspi", for: .normal)
        primaryButton.backgroundColor = .systemRed
        secondaryButton.isHidden = true
    }

    private func configurePlace(_ place: Place, userLocation: CLLocation?) {
        heroImageView.contentMode = .scaleAspectFill
        heroImageView.tintColor = place.isCarWash ? .systemCyan : Theme.accent

        // загружаю статичную карту 2гис через kingfisher
        let fallback = UIImage(systemName: place.iconName)
        if let mapURL = place.staticMapURL {
            heroImageView.kf.setImage(with: mapURL, placeholder: fallback)
        } else {
            heroImageView.contentMode = .center
            heroImageView.image = fallback
        }

        titleLabel.text = place.name
        subtitleLabel.text = place.displayAddress

        if let status = place.todayScheduleStatus {
            badgeLabel.text = status.isOpen ? "● \(status.text)" : status.text
            badgeLabel.textColor = status.isOpen ? Theme.green : Theme.textSecondary
        } else {
            badgeLabel.text = place.categoryTitle
            badgeLabel.textColor = Theme.accent
        }

        sectionTitleLabel.text = "Details"
        setSpecs(
            ("Category", place.categoryTitle),
            ("Rating", place.reviewsSummary),
            ("Distance", place.distanceText(from: userLocation) ?? "Almaty"),
            ("Hours Today", place.todayScheduleStatus?.text ?? "See in 2GIS")
        )

        // для сто и мойки показываю две кнопки рядом: 2гис и apple maps
        primaryButton.setTitle("Open in 2GIS", for: .normal)
        primaryButton.backgroundColor = .systemGreen

        secondaryButton.isHidden = false
        secondaryButton.setTitle("Apple Maps", for: .normal)
        secondaryButton.backgroundColor = Theme.accent
    }

    private func setSpecs(
        _ s1: (String, String),
        _ s2: (String, String),
        _ s3: (String, String),
        _ s4: (String, String)
    ) {
        spec1TitleLabel.text = s1.0
        spec1ValueLabel.text = s1.1
        spec2TitleLabel.text = s2.0
        spec2ValueLabel.text = s2.1
        spec3TitleLabel.text = s3.0
        spec3ValueLabel.text = s3.1
        spec4TitleLabel.text = s4.0
        spec4ValueLabel.text = s4.1
    }

    // собираю ссылку поиска на kaspi.kz по бренду и названию детали
    private func kaspiSearchURL(for consumable: Consumable) -> URL? {
        let query: String
        if consumable.name.lowercased().contains(consumable.brand.lowercased()) {
            query = consumable.name
        } else {
            query = "\(consumable.brand) \(consumable.name)"
        }

        var components = URLComponents(string: "https://kaspi.kz/shop/search/")
        components?.queryItems = [URLQueryItem(name: "text", value: query)]
        return components?.url
    }

    // MARK: - Actions

    @objc private func heroImageTapped() {
        // по нажатию на карту открываю точку в 2гис
        guard case .place(let place, _) = item, let url = place.twoGISURL else { return }
        UIApplication.shared.open(url)
    }

    @IBAction private func primaryButtonTapped(_ sender: UIButton) {
        guard let item = item else { return }

        switch item {
        case .part(let consumable):
            if let url = kaspiSearchURL(for: consumable) {
                UIApplication.shared.open(url)
            }

        case .place(let place, _):
            if let url = place.twoGISURL {
                UIApplication.shared.open(url)
            }
        }
    }

    @IBAction private func secondaryButtonTapped(_ sender: UIButton) {
        guard case .place(let place, _) = item, let url = place.appleMapsURL else { return }
        UIApplication.shared.open(url)
    }
}
