//
//  ServicePlace.swift
//  PitStop
//
//  Created by Гостевой on 18.12.2026.
//

import Foundation

enum ServicePlaceType: String, Codable {
    case repair
    case wash

    var badgeTitle: String {
        switch self {
        case .repair: return "STO / Repair"
        case .wash: return "Car Wash"
        }
    }

    var iconName: String {
        switch self {
        case .repair: return "wrench.and.screwdriver.fill"
        case .wash: return "drop.fill"
        }
    }
}

struct ServicePlace: Codable {
    let id: String
    let name: String
    let address: String
    let rating: Double?
    let reviewCount: Int
    let type: ServicePlaceType
    let lat: Double?
    let lon: Double?
    let scheduleNote: String

    var ratingText: String {
        guard let rating = rating, rating > 0 else { return "2GIS" }
        return String(format: "★ %.1f", rating)
    }

    var subtitleText: String {
        "\(type.badgeTitle) • \(address)"
    }

    var twoGISURL: URL? {
        let firmID = id.components(separatedBy: "_").first ?? id
        return URL(string: "https://2gis.kz/almaty/firm/\(firmID)")
    }
}
