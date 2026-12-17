//
//  ConsumableService.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation

final class ConsumableService {

    static let shared = ConsumableService()
    private init() {}

    // тяну свой json с расходниками напрямую с гитхаба
    private let urlString = "https://raw.githubusercontent.com/miclickk/FinalProject/main/api/consumables.json"

    func fetchConsumables(completion: @escaping (Result<[Consumable], Error>) -> Void) {
        guard let url = URL(string: urlString) else {
            DispatchQueue.main.async { completion(.failure(NetworkError.invalidURL)) }
            return
        }

        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                DispatchQueue.main.async { completion(.failure(error)) }
                return
            }

            // проверяю что пришел нормальный 2xx статус
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                print("Consumables HTTP status:", (response as? HTTPURLResponse)?.statusCode ?? -1)
                DispatchQueue.main.async { completion(.failure(NetworkError.badResponse)) }
                return
            }

            guard let data = data else {
                DispatchQueue.main.async { completion(.failure(NetworkError.emptyData)) }
                return
            }

            do {
                let decoded = try JSONDecoder().decode(ConsumableResponse.self, from: data)
                // кидаю результат в главный поток для обновления таблицы
                DispatchQueue.main.async { completion(.success(decoded.items)) }
            } catch {
                DispatchQueue.main.async { completion(.failure(error)) }
            }
        }.resume()
    }
}
