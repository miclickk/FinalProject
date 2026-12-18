//
//  GarageModels.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation

// модель машины пользователя для гаража
struct Vehicle: Codable, Equatable {
    let id: String
    let year: Int
    let make: String
    let model: String
    var mileageKm: Int
    var nextOilKm: Int

    var fullTitle: String {
        "\(year) \(make) \(model)"
    }

    var shortName: String {
        "\(make) \(model)"
    }

    var mileageSubtitle: String {
        "\(mileageKm.spacedText) km • Next Oil: \(nextOilKm.spacedText) km"
    }
}
