//
//  PlaceModels.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation

// корневая структура ответа от 2гис, внутри лежит result и массив items
struct TwoGISResponse: Decodable {
    let result: TwoGISResult?
}

struct TwoGISResult: Decodable {
    let items: [Place]?
}

struct Place: Decodable {
    let id: String
    let name: String
    let addressName: String?
    let reviews: PlaceReviews?
    let point: PlacePoint?

    // связываю snake_case из json с обычным camelcase в swift
    enum CodingKeys: String, CodingKey {
        case id, name, reviews, point
        case addressName = "address_name"
    }

    var displayAddress: String {
        addressName ?? "Адрес не указан"
    }

    var ratingText: String {
        guard let rating = reviews?.generalRating else {
            return "Нет рейтинга"
        }
        return String(format: "%.1f ★", rating)
    }

    // собираю ссылку чтобы по кнопке открывать карточку точки прямо в 2гис
    var twoGISURL: URL? {
        let cleanID = id.components(separatedBy: "_").first ?? id
        return URL(string: "https://2gis.kz/almaty/firm/\(cleanID)")
    }
}

struct PlaceReviews: Decodable {
    let generalRating: Double?

    enum CodingKeys: String, CodingKey {
        case generalRating = "general_rating"
    }
}

struct PlacePoint: Decodable {
    let lat: Double
    let lon: Double
}
