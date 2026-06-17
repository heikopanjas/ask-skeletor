import Foundation

nonisolated private struct AnthropicModelEntry: Codable, Sendable {
    let id: String
}

nonisolated private struct AnthropicModelsResponse: Codable, Sendable {
    let data: [AnthropicModelEntry]
}

nonisolated private struct AnthropicMessage: Encodable, Sendable {
    let role: String
    let content: String
}

nonisolated private struct AnthropicRequestBody: Encodable, Sendable {
    let model: String
    let max_tokens: Int
    let stream: Bool
    let system: String?
    let messages: [AnthropicMessage]
}

nonisolated private struct AnthropicStreamDelta: Decodable, Sendable {
    let type: String
    let text: String?
}

nonisolated private struct AnthropicStreamEvent: Decodable, Sendable {
    let type: String
    let delta: AnthropicStreamDelta?
}

nonisolated struct AnthropicService: ChatServiceProtocol, Sendable {
    private let messagesEndpointUrl = "https://api.anthropic.com/v1/messages"
    private let modelsEndpointUrl = "https://api.anthropic.com/v1/models"
    private let anthropicVersion = "2023-06-01"
    private let maxTokens = 8192

    nonisolated func fetchModels() async throws -> [String] {
        let apiKey = try ProviderAPIKeyStore.requiredAPIKey(for: .anthropic)
        guard let url = URL(string: modelsEndpointUrl) else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(anthropicVersion, forHTTPHeaderField: "anthropic-version")

        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(AnthropicModelsResponse.self, from: data)
        return response.data.map { $0.id }
    }

    nonisolated func sendStreamMessage(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, Error> {
        let (stream, continuation) = AsyncThrowingStream<String, Error>.makeStream()
        let task = Task {
            do {
                let apiKey = try ProviderAPIKeyStore.requiredAPIKey(for: .anthropic)
                let systemMessage = messages.first(where: { $0.role == .system })?.content
                let conversationMessages = messages.filter({ $0.role != .system }).map({
                    AnthropicMessage(role: $0.role.rawValue, content: $0.content)
                })
                let body = AnthropicRequestBody(
                    model: model,
                    max_tokens: maxTokens,
                    stream: true,
                    system: systemMessage,
                    messages: conversationMessages
                )

                guard let url = URL(string: messagesEndpointUrl) else {
                    continuation.finish(throwing: URLError(.badURL))
                    return
                }

                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
                request.setValue(anthropicVersion, forHTTPHeaderField: "anthropic-version")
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
                    guard let jsonData = payload.data(using: .utf8),
                        let event = try? jsonDecoder.decode(AnthropicStreamEvent.self, from: jsonData),
                        event.type == "content_block_delta",
                        let delta = event.delta,
                        delta.type == "text_delta",
                        let text = delta.text,
                        text.isEmpty == false
                    else {
                        continue
                    }
                    continuation.yield(text)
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
