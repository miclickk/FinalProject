//
//  SecretsManager.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation

// свои сетевые ошибки чтобы сразу показывать нормальный текст на экране connection error
enum NetworkError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case badResponse
    case emptyData

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "API key is missing in Secrets.plist"
        case .invalidURL: return "Invalid request URL"
        case .badResponse: return "Server returned an error"
        case .emptyData: return "Empty response from server"
        }
    }
}

// достаю ключи из локального secrets.plist чтобы не светить их на гитхабе
enum SecretsManager {
    static var twoGISKey: String { readKey("TWOGIS_API_KEY") }
    static var geminiKey: String { readKey("GEMINI_API_KEY") }

    private static func readKey(_ name: String) -> String {
        guard
            let path = Bundle.main.path(forResource: "Secrets", ofType: "plist"),
            let dict = NSDictionary(contentsOfFile: path),
            let value = dict[name] as? String
        else {
            return ""
        }
        return value
    }
}
