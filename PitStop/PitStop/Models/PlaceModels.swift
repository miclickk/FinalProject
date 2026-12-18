//
//  PlaceModels.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation
import CoreLocation

// корневая структура ответа от 2гис, внутри лежит result и массив items
struct TwoGISResponse: Decodable {
    let result: TwoGISResult?
}

struct TwoGISResult: Decodable {
    let items: [Place]?
}

struct Place: Codable {
    let id: String
    let name: String
    let addressName: String?
    let reviews: PlaceReviews?
    let point: PlacePoint?
    let rubrics: [PlaceRubric]?
    let schedule: PlaceSchedule?

    // связываю snake_case из json с обычным camelcase в swift
    enum CodingKeys: String, CodingKey {
        case id, name, reviews, point, rubrics, schedule
        case addressName = "address_name"
    }

    var displayAddress: String {
        addressName ?? "Almaty"
    }

    var isCarWash: Bool {
        if let rubrics = rubrics {
            let hasWashRubric = rubrics.contains { rubric in
                let alias = rubric.alias?.lowercased() ?? ""
                let title = rubric.name?.lowercased() ?? ""
                return alias.contains("mojjk") || alias.contains("moyk") || title.contains("мойк")
            }
            if hasWashRubric { return true }
        }
        let lowerName = name.lowercased()
        return lowerName.contains("мойк") || lowerName.contains("wash") || lowerName.contains("мой сам")
    }

    var categoryTitle: String {
        isCarWash ? "Car Wash" : "STO / Repair"
    }

    var iconName: String {
        isCarWash ? "drop.fill" : "wrench.and.screwdriver.fill"
    }

    var hasRating: Bool {
        (reviews?.generalRating ?? 0) > 0
    }

    var ratingText: String {
        guard let rating = reviews?.generalRating, rating > 0 else {
            return "2GIS"
        }
        return String(format: "%.1f ★", rating)
    }

    var reviewsSummary: String {
        guard let rating = reviews?.generalRating, rating > 0 else {
            return "No rating yet"
        }
        if let count = reviews?.generalReviewCount, count > 0 {
            return String(format: "%.1f ★ (%d)", rating, count)
        }
        return String(format: "%.1f ★", rating)
    }

    var todayScheduleStatus: (text: String, isOpen: Bool)? {
        guard let schedule = schedule else { return nil }

        if schedule.is24x7 == true {
            return ("24/7", true)
        }

        guard let hours = schedule.todayHours,
              let from = hours.from,
              let to = hours.to else {
            return nil
        }

        if from == "00:00" && (to == "24:00" || to == "00:00") {
            return ("24/7", true)
        }

        if Self.isCurrentTimeWithin(from: from, to: to) {
            return ("Open till \(to)", true)
        } else {
            return ("\(from)–\(to)", false)
        }
    }

    func distanceText(from userLocation: CLLocation?) -> String? {
        guard let point = point, let userLocation = userLocation else { return nil }
        let placeLocation = CLLocation(latitude: point.lat, longitude: point.lon)
        let meters = userLocation.distance(from: placeLocation)
        if meters < 1000 {
            return "\(Int(meters.rounded())) m"
        }
        return String(format: "%.1f km", meters / 1000.0)
    }

    func cardSubtitle(from userLocation: CLLocation?) -> String {
        var parts: [String] = []
        if let dist = distanceText(from: userLocation) {
            parts.append(dist)
        }
        if let status = todayScheduleStatus?.text {
            parts.append(status)
        }
        parts.append(displayAddress)
        return parts.joined(separator: " • ")
    }

    // статичная мини-карта 2гис с маркером (в static api координаты идут как lat,lon)
    var staticMapURL: URL? {
        guard let point = point else { return nil }
        let key = SecretsManager.twoGISKey
        guard !key.isEmpty else { return nil }
        return URL(string: "https://static.maps.2gis.com/1.0?s=600x400&z=16&pt=\(point.lat),\(point.lon)&key=\(key)")
    }

    // собираю ссылку чтобы по кнопке открывать карточку точки прямо в 2гис
    var twoGISURL: URL? {
        let cleanID = id.components(separatedBy: "_").first ?? id
        return URL(string: "https://2gis.kz/almaty/firm/\(cleanID)")
    }

    // маршрут в Apple Maps по координатам
    var appleMapsURL: URL? {
        guard let point = point else { return nil }
        let encodedName = name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "PitStop"
        return URL(string: "http://maps.apple.com/?daddr=\(point.lat),\(point.lon)&q=\(encodedName)")
    }

    private static func isCurrentTimeWithin(from: String, to: String) -> Bool {
        guard let fromMinutes = parseMinutes(from),
              let toMinutes = parseMinutes(to) else {
            return false
        }
        let comps = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let nowMinutes = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)

        if toMinutes >= fromMinutes {
            return nowMinutes >= fromMinutes && nowMinutes < toMinutes
        } else {
            return nowMinutes >= fromMinutes || nowMinutes < toMinutes
        }
    }

    private static func parseMinutes(_ value: String) -> Int? {
        let parts = value.split(separator: ":")
        guard parts.count == 2,
              let h = Int(parts[0]),
              let m = Int(parts[1]) else {
            return nil
        }
        return h * 60 + m
    }
}

struct PlaceReviews: Codable {
    let generalRating: Double?
    let generalReviewCount: Int?

    enum CodingKeys: String, CodingKey {
        case generalRating = "general_rating"
        case generalReviewCount = "general_review_count"
    }
}

struct PlacePoint: Codable {
    let lat: Double
    let lon: Double
}

struct PlaceRubric: Codable {
    let id: String?
    let name: String?
    let alias: String?
    let kind: String?
}

struct PlaceSchedule: Codable {
    let mon: PlaceScheduleDay?
    let tue: PlaceScheduleDay?
    let wed: PlaceScheduleDay?
    let thu: PlaceScheduleDay?
    let fri: PlaceScheduleDay?
    let sat: PlaceScheduleDay?
    let sun: PlaceScheduleDay?
    let is24x7: Bool?

    enum CodingKeys: String, CodingKey {
        case mon = "Mon"
        case tue = "Tue"
        case wed = "Wed"
        case thu = "Thu"
        case fri = "Fri"
        case sat = "Sat"
        case sun = "Sun"
        case is24x7 = "is_24x7"
    }

    var todayHours: PlaceWorkingHours? {
        let weekday = Calendar.current.component(.weekday, from: Date())
        let day: PlaceScheduleDay?
        switch weekday {
        case 1: day = sun
        case 2: day = mon
        case 3: day = tue
        case 4: day = wed
        case 5: day = thu
        case 6: day = fri
        case 7: day = sat
        default: day = nil
        }
        return day?.workingHours?.first
    }
}

struct PlaceScheduleDay: Codable {
    let workingHours: [PlaceWorkingHours]?

    enum CodingKeys: String, CodingKey {
        case workingHours = "working_hours"
    }
}

struct PlaceWorkingHours: Codable {
    let from: String?
    let to: String?
}
