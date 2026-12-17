//
//  GeminiService.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//


import Foundation

// структуры под запрос и ответ
private struct GeminiRequest: Encodable {
    let contents: [GeminiContent]
    let generationConfig: GeminiGenerationConfig
}

private struct GeminiGenerationConfig: Encodable {
    let thinkingConfig: GeminiThinkingConfig
}

private struct GeminiThinkingConfig: Encodable {
    let thinkingBudget: Int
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

    private let model = "gemini-flash-lite-latest"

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

        let prompt = """
        Ты автомеханик в приложении PitStop(Приложение для удобного поиска
        товаров для авто, не СТО) (Алматы).
        Машина клиента: \(vehicle.fullTitle), пробег \(vehicle.mileageKm) км.
        Отвечай кратко (2-4 предложения), без markdown-звёздочек, на том же языке, что и вопрос.
        Вопрос: \(question)
        """


        let body = GeminiRequest(
            contents: [GeminiContent(parts: [GeminiPart(text: prompt)])],
            generationConfig: GeminiGenerationConfig(
                thinkingConfig: GeminiThinkingConfig(thinkingBudget: 128)
            )
        )

        guard let httpBody = try? JSONEncoder().encode(body) else {
            DispatchQueue.main.async { completion(.failure(NetworkError.emptyData)) }
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = httpBody

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Gemini network error:", error.localizedDescription)
                DispatchQueue.main.async { completion(.failure(error)) }
                return
            }

            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? -1
                let bodyText = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                print("Gemini HTTP status:", status, bodyText)
                DispatchQueue.main.async { completion(.failure(NetworkError.badResponse)) }
                return
            }

            guard let data = data else {
                DispatchQueue.main.async { completion(.failure(NetworkError.emptyData)) }
                return
            }

            do {
                let decoded = try JSONDecoder().decode(GeminiResponse.self, from: data)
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
