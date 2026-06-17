import Foundation

nonisolated private struct OpenAIMessage: Codable, Sendable {
    let role: ChatRole
    let content: String
}

nonisolated private struct OpenAIRequestBody: Encodable, Sendable {
    let model: String
    let messages: [OpenAIMessage]
    let stream: Bool
}

nonisolated private struct OpenAIModel: Codable, Sendable {
    let id: String
    let object: String
    let created: Int
    let owned_by: String
}

nonisolated private struct OpenAIModelsResponse: Codable, Sendable {
    let object: String
    let data: [OpenAIModel]
}

nonisolated private struct OpenAIStreamDelta: Decodable, Sendable {
    let content: String?
}

nonisolated private struct OpenAIStreamChoice: Decodable, Sendable {
    let delta: OpenAIStreamDelta
}

nonisolated private struct OpenAIStreamResponse: Decodable, Sendable {
    let choices: [OpenAIStreamChoice]
}

nonisolated struct OpenAIService: ChatServiceProtocol, Sendable {
    private let endpointUrl = "https://api.openai.com/v1/chat/completions"
    private let modelsEndpointUrl = "https://api.openai.com/v1/models"

    nonisolated func fetchModels() async throws -> [String] {
        let apiKey = try ProviderAPIKeyStore.requiredAPIKey(for: .openai)
        guard let url = URL(string: modelsEndpointUrl) else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(OpenAIModelsResponse.self, from: data)
        return response.data.map { $0.id }
    }

    nonisolated func sendStreamMessage(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, Error> {
        let (stream, continuation) = AsyncThrowingStream<String, Error>.makeStream()
        let task = Task {
            do {
                let apiKey = try ProviderAPIKeyStore.requiredAPIKey(for: .openai)
                let openAIMessages = messages.map({ OpenAIMessage(role: $0.role, content: $0.content) })
                let body = OpenAIRequestBody(model: model, messages: openAIMessages, stream: true)

                guard let url = URL(string: endpointUrl) else {
                    continuation.finish(throwing: URLError(.badURL))
                    return
                }

                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try JSONEncoder().encode(body)

                let (bytes, response) = try await URLSession.shared.bytes(for: request)

                guard let httpResponse = response as? HTTPURLResponse,
                    httpResponse.statusCode == 200
                else {
                    continuation.finish(throwing: URLError(.badServerResponse))
                    return
                }

                let jsonDecoder = JSONDecoder()
                for try await line in bytes.lines where line.hasPrefix("data: ") {
                    try Task.checkCancellation()
                    let payload = String(line.dropFirst(6))
                    if payload.trimmingCharacters(in: .whitespacesAndNewlines) == "[DONE]" {
                        break
                    }
                    guard let jsonData = payload.data(using: .utf8),
                        let streamResponse = try? jsonDecoder.decode(OpenAIStreamResponse.self, from: jsonData),
                        let content = streamResponse.choices.first?.delta.content,
                        content.isEmpty == false
                    else {
                        continue
                    }
                    continuation.yield(content)
                }

                continuation.finish()
            }
            catch {
                continuation.finish(throwing: error)
            }
        }
        continuation.onTermination = { @Sendable _ in
            task.cancel()
        }
        return stream
    }
}
