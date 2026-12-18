//
//  ConsumableModels.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation

// общий протокол для расходников и мест из 2гис чтобы одинаково отдавать тайтл и сабтайтл
protocol PitStopItem {
    var id: String { get }
    var displayTitle: String { get }
    var displaySubtitle: String { get }
    var iconName: String { get }
}

struct ConsumableResponse: Decodable {
    let items: [Consumable]
}

struct Consumable: Codable {
    let id: String
    let name: String
    let brand: String
    let oemNumber: String
    let category: String
    let priceKzt: Int
    let inStock: Bool
    let description: String
    let fitsModels: [String]
    let imageURL: String
    let specs: [ConsumableSpec]

    // маплю ключи из json в нормальные названия полей
    enum CodingKeys: String, CodingKey {
        case id, name, brand, category, description, specs
        case oemNumber = "oem_number"
        case priceKzt = "price_kzt"
        case inStock = "in_stock"
        case fitsModels = "fits_models"
        case imageURL = "image_url"
    }

    var formattedPrice: String {
        "\(priceKzt.spacedText) ₸"
    }

    var stockText: String {
        inStock ? "In Stock" : "Out of Stock"
    }

    // системная иконка по категории если картинка не загрузилась
    var iconName: String {
        switch category {
        case "Motor Oil": return "drop.fill"
        case "Filters": return "line.3.horizontal.decrease.circle.fill"
        case "Antifreeze": return "snowflake"
        case "Batteries": return "battery.100.bolt"
        case "Brakes": return "circle.circle.fill"
        default: return "wrench.fill"
        }
    }

    // проверяю подходит ли расходник к активной машине из гаража
    func fits(vehicleShortName: String) -> Bool {
        fitsModels.contains { $0.localizedCaseInsensitiveContains(vehicleShortName) }
    }
}

struct ConsumableSpec: Codable {
    let title: String
    let value: String
}

// подписываю обе модели под общий протокол через extension
extension Consumable: PitStopItem {
    var displayTitle: String { name }
    var displaySubtitle: String { "\(brand) • \(stockText)" }
}

extension Place: PitStopItem {
    var displayTitle: String { name }
    var displaySubtitle: String { "\(displayAddress) • \(ratingText)" }
}

// делаю красивое форматирование чисел с пробелом, типа 24500 в 24 500
extension Int {
    var spacedText: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = " "
        return formatter.string(from: NSNumber(value: self)) ?? "\(self)"
    }
}
