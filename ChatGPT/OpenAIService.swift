import Foundation

class OpenAIService {
    private let endpointUrl = "https://api.openai.com/v1/chat/completions"

    struct Body: Encodable {
        let model: String
        let messages: [Message]
        let stream: Bool
    }

    struct Message: Codable {
        let role: ChatRole
        let content: String
    }

    struct Choice: Decodable {
        let message: Message
    }

    struct Response: Decodable {
        let choices: [Choice]
    }

    func sendMessage(messages: [ChatMessage]) async -> Response? {
        let openAIMessages = messages.map({ Message(role: $0.role, content: $0.content) })
        let body = Body(model: "gpt-4o-2024-05-13", messages: openAIMessages, stream: false)

        guard let url = URL(string: endpointUrl) else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(Constants.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            request.httpBody = try JSONEncoder().encode(body)
            let (data, _) = try await URLSession.shared.data(for: request)
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            print("Error: \(error)")
            return nil
        }
    }

    func sendStreamMessage(messages: [ChatMessage]) -> AsyncThrowingStream<String, Error> {
        return AsyncThrowingStream { continuation in
            Task {
                let openAIMessages = messages.map({ Message(role: $0.role, content: $0.content) })
                let body = Body(model: "gpt-4o-2024-05-13", messages: openAIMessages, stream: true)

                guard let url = URL(string: endpointUrl) else {
                    continuation.finish(throwing: URLError(.badURL))
                    return
                }

                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.setValue("Bearer \(Constants.apiKey)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")

                do {
                    request.httpBody = try JSONEncoder().encode(body)

                    let (bytes, response) = try await URLSession.shared.bytes(for: request)

                    guard let httpResponse = response as? HTTPURLResponse,
                          httpResponse.statusCode == 200 else {
                        continuation.finish(throwing: URLError(.badServerResponse))
                        return
                    }

                    for try await line in bytes.lines {
                        if line.hasPrefix("data: ") {
                            let data = String(line.dropFirst(6))
                            if data.trimmingCharacters(in: .whitespacesAndNewlines) == "[DONE]" {
                                break
                            }
                            continuation.yield(data)
                        }
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}
