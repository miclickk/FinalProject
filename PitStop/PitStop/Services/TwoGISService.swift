//
//  TwoGISService.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation
import CoreLocation

private struct TwoGISMetaResponse: Decodable {
    let meta: TwoGISMeta?
    let result: TwoGISResult?
}

private struct TwoGISMeta: Decodable {
    let code: Int?
    let error: TwoGISError?
}

private struct TwoGISError: Decodable {
    let message: String?
    let type: String?
}

final class TwoGISService {

    static let shared = TwoGISService()
    private init() {}

    private let cacheKey = "pitstop_2gis_places_cache"
    private(set) var cachedPlaces: [Place] = []
    private(set) var lastUserLocation: CLLocation = CLLocation(
        latitude: LocationService.fallbackCoordinate.latitude,
        longitude: LocationService.fallbackCoordinate.longitude
    )

    private let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        return URLSession(configuration: config)
    }()

    func searchPlaces(
        query: String,
        forceRefresh: Bool = true,
        completion: @escaping (Result<[Place], Error>) -> Void
    ) {
        if forceRefresh {
            cachedPlaces.removeAll()
            UserDefaults.standard.removeObject(forKey: cacheKey)
        } else {
            if !cachedPlaces.isEmpty {
                print("2GIS: loaded \(cachedPlaces.count) places from memory")
                DispatchQueue.main.async { completion(.success(self.cachedPlaces)) }
                return
            }
            if let saved = loadFromDisk(), !saved.isEmpty {
                cachedPlaces = saved
                print("2GIS: loaded \(saved.count) places from disk cache")
                DispatchQueue.main.async { completion(.success(saved)) }
                return
            }
        }

        let apiKey = SecretsManager.twoGISKey
        guard !apiKey.isEmpty else {
            DispatchQueue.main.async { completion(.failure(NetworkError.missingAPIKey)) }
            return
        }

        LocationService.shared.getCurrentCoordinate { [weak self] coordinate in
            guard let self = self else { return }

            self.lastUserLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            // 2гис принимает точку в порядке долгота,широта
            let pointString = "\(coordinate.longitude),\(coordinate.latitude)"
            print("2GIS: searching near \(coordinate.latitude), \(coordinate.longitude)")

            if query == "автомойка СТО" {
                self.fetchCombinedPlaces(point: pointString, apiKey: apiKey, completion: completion)
            } else {
                self.requestItems(query: query, point: pointString, pageSize: 10, apiKey: apiKey) { result in
                    if case .success(let places) = result, !places.isEmpty {
                        self.cachedPlaces = places
                        self.saveToDisk(places)
                    }
                    DispatchQueue.main.async { completion(result) }
                }
            }
        }
    }

    // делаю два параллельных запроса на сто и мойки, потом собираю общий список через dispatchgroup
    private func fetchCombinedPlaces(
        point: String,
        apiKey: String,
        completion: @escaping (Result<[Place], Error>) -> Void
    ) {
        let group = DispatchGroup()
        let syncQueue = DispatchQueue(label: "com.pitstop.twogis.sync")

        var stoPlaces: [Place] = []
        var washPlaces: [Place] = []
        var lastError: Error?

        group.enter()
        requestItems(query: "автосервис", point: point, pageSize: 5, apiKey: apiKey) { result in
            syncQueue.async {
                switch result {
                case .success(let items): stoPlaces = items
                case .failure(let error): lastError = error
                }
                group.leave()
            }
        }

        group.enter()
        requestItems(query: "автомойка", point: point, pageSize: 5, apiKey: apiKey) { result in
            syncQueue.async {
                switch result {
                case .success(let items): washPlaces = items
                case .failure(let error): lastError = error
                }
                group.leave()
            }
        }

        group.notify(queue: .main) {
            var merged: [Place] = []
            var seenIDs = Set<String>()
            let maxCount = max(stoPlaces.count, washPlaces.count)

            for i in 0..<maxCount {
                if i < stoPlaces.count, seenIDs.insert(stoPlaces[i].id).inserted {
                    merged.append(stoPlaces[i])
                }
                if i < washPlaces.count, seenIDs.insert(washPlaces[i].id).inserted {
                    merged.append(washPlaces[i])
                }
            }

            if !merged.isEmpty {
                self.cachedPlaces = merged
                self.saveToDisk(merged)
                print("2GIS: fetched \(merged.count) places from API")
                completion(.success(merged))
            } else {
                completion(.failure(lastError ?? NetworkError.emptyData))
            }
        }
    }

    private func requestItems(
        query: String,
        point: String,
        pageSize: Int,
        apiKey: String,
        useMinimalParams: Bool = false,
        completion: @escaping (Result<[Place], Error>) -> Void
    ) {
        var components = URLComponents(string: "https://catalog.api.2gis.com/3.0/items")
        if useMinimalParams {
            components?.queryItems = [
                URLQueryItem(name: "q", value: query),
                URLQueryItem(name: "point", value: point),
                URLQueryItem(name: "radius", value: "15000"),
                URLQueryItem(name: "page_size", value: "\(pageSize)"),
                URLQueryItem(name: "key", value: apiKey)
            ]
        } else {
            components?.queryItems = [
                URLQueryItem(name: "q", value: query),
                URLQueryItem(name: "type", value: "branch"),
                URLQueryItem(name: "point", value: point),
                URLQueryItem(name: "radius", value: "15000"),
                URLQueryItem(name: "sort", value: "distance"),
                URLQueryItem(name: "page_size", value: "\(pageSize)"),
                URLQueryItem(name: "fields", value: "items.reviews,items.point,items.schedule,items.rubrics"),
                URLQueryItem(name: "key", value: apiKey)
            ]
        }

        guard let url = components?.url else {
            completion(.failure(NetworkError.invalidURL))
            return
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.assumesHTTP3Capable = false

        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }

            if let error = error {
                print("2GIS network error:", error.localizedDescription)
                completion(.failure(error))
                return
            }

            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            guard let data = data else {
                completion(.failure(NetworkError.emptyData))
                return
            }

            let bodyText = String(data: data, encoding: .utf8) ?? ""
            // если ключ не пускает расширенные поля с 403, повторяю с базовыми параметрами
            if status == 403, !useMinimalParams {
                self.requestItems(
                    query: query,
                    point: point,
                    pageSize: pageSize,
                    apiKey: apiKey,
                    useMinimalParams: true,
                    completion: completion
                )
                return
            }

            guard (200...299).contains(status) else {
                print("2GIS HTTP \(status):", bodyText)
                completion(.failure(NetworkError.badResponse))
                return
            }

            do {
                let decoded = try JSONDecoder().decode(TwoGISMetaResponse.self, from: data)

                if let metaError = decoded.meta?.error {
                    if decoded.meta?.code == 403, !useMinimalParams {
                        self.requestItems(
                            query: query,
                            point: point,
                            pageSize: pageSize,
                            apiKey: apiKey,
                            useMinimalParams: true,
                            completion: completion
                        )
                        return
                    }

                    let msg = metaError.message ?? metaError.type ?? "2GIS error"
                    print("2GIS meta error [\(query)]:", bodyText)
                    let err = NSError(
                        domain: "TwoGIS",
                        code: decoded.meta?.code ?? -1,
                        userInfo: [NSLocalizedDescriptionKey: "2GIS: \(msg)"]
                    )
                    completion(.failure(err))
                    return
                }

                let items = decoded.result?.items ?? []
                completion(.success(items))
            } catch {
                print("2GIS decode error:", error, bodyText)
                completion(.failure(error))
            }
        }.resume()
    }

    private func saveToDisk(_ places: [Place]) {
        guard let data = try? JSONEncoder().encode(places) else { return }
        UserDefaults.standard.set(data, forKey: cacheKey)
    }

    private func loadFromDisk() -> [Place]? {
        guard let data = UserDefaults.standard.data(forKey: cacheKey) else { return nil }
        return try? JSONDecoder().decode([Place].self, from: data)
    }
}
