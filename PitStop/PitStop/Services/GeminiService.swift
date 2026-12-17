//
//  GeminiService.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation

// минимальные структуры под формат запроса и ответа gemini api
private struct GeminiRequest: Encodable {
    let contents: [GeminiContent]
}

private struct GeminiContent: Codable {
    let parts: [GeminiPart]
}

private struct GeminiPart: Codable {
    let text: String
}

private struct GeminiResponse: Decodable {
    let candidates: [GeminiCandidate]?
}

private struct GeminiCandidate: Decodable {
    let content: GeminiContent?
}

final class GeminiService {

    static let shared = GeminiService()
    private init() {}

    // если что модель можно поменять в одной строчке тут
    private let model = "gemini-2.5-flash"

    func askMechanic(
        question: String,
        vehicle: Vehicle,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        let key = SecretsManager.geminiKey
        guard !key.isEmpty else {
            DispatchQueue.main.async { completion(.failure(NetworkError.missingAPIKey)) }
            return
        }

        let urlString = "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(key)"
        guard let url = URL(string: urlString) else {
            DispatchQueue.main.async { completion(.failure(NetworkError.invalidURL)) }
            return
        }

        // сразу подкидываю активную машину и пробег в промпт чтобы ответы были конкретными
        let prompt = """
        Ты автомеханик в приложении PitStop (Алматы).
        Машина клиента: \(vehicle.fullTitle), пробег \(vehicle.mileageKm) км.
        Отвечай кратко, без markdown-звёздочек, на том же языке, что и вопрос.
        Вопрос: \(question)
        """

        let body = GeminiRequest(contents: [
            GeminiContent(parts: [GeminiPart(text: prompt)])
        ])

        guard let httpBody = try? JSONEncoder().encode(body) else {
            DispatchQueue.main.async { completion(.failure(NetworkError.emptyData)) }
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = httpBody

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                DispatchQueue.main.async { completion(.failure(error)) }
                return
            }

            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                print("Gemini HTTP status:", (response as? HTTPURLResponse)?.statusCode ?? -1)
                DispatchQueue.main.async { completion(.failure(NetworkError.badResponse)) }
                return
            }

            guard let data = data else {
                DispatchQueue.main.async { completion(.failure(NetworkError.emptyData)) }
                return
            }

            do {
                let decoded = try JSONDecoder().decode(GeminiResponse.self, from: data)
                // вытаскиваю текст ответа и чищу лишние пробелы и переносы по краям
                let text = decoded.candidates?.first?.content?.parts.first?.text ?? ""
                let cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)

                guard !cleanText.isEmpty else {
                    DispatchQueue.main.async { completion(.failure(NetworkError.emptyData)) }
                    return
                }

                DispatchQueue.main.async { completion(.success(cleanText)) }
            } catch {
                DispatchQueue.main.async { completion(.failure(error)) }
            }
        }.resume()
    }
}
