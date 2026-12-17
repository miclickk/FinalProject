//
//  TwoGISService.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation

final class TwoGISService {

    // делаю синглтон чтобы дергать сервис с любого экрана
    static let shared = TwoGISService()
    private init() {}

    func searchPlaces(query: String, completion: @escaping (Result<[Place], Error>) -> Void) {
        let key = SecretsManager.twoGISKey
        guard !key.isEmpty else {
            DispatchQueue.main.async { completion(.failure(NetworkError.missingAPIKey)) }
            return
        }

        // собираю ссылку через urlcomponents чтобы нормально закодировались кириллица и пробелы
        var components = URLComponents(string: "https://catalog.api.2gis.com/3.0/items")
        components?.queryItems = [
            URLQueryItem(name: "q", value: "\(query) Алматы"),
            URLQueryItem(name: "fields", value: "items.point,items.reviews,items.address"),
            URLQueryItem(name: "page_size", value: "20"),
            URLQueryItem(name: "key", value: key)
        ]

        guard let url = components?.url else {
            DispatchQueue.main.async { completion(.failure(NetworkError.invalidURL)) }
            return
        }

        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                DispatchQueue.main.async { completion(.failure(error)) }
                return
            }

            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                print("2GIS HTTP status:", (response as? HTTPURLResponse)?.statusCode ?? -1)
                DispatchQueue.main.async { completion(.failure(NetworkError.badResponse)) }
                return
            }

            guard let data = data else {
                DispatchQueue.main.async { completion(.failure(NetworkError.emptyData)) }
                return
            }

            do {
                let decoded = try JSONDecoder().decode(TwoGISResponse.self, from: data)
                let places = decoded.result?.items ?? []
                // возвращаюсь на главный поток потому что ui обновляется только в main
                DispatchQueue.main.async { completion(.success(places)) }
            } catch {
                DispatchQueue.main.async { completion(.failure(error)) }
            }
        }.resume()
    }
}
