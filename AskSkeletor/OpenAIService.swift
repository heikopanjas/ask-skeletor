import Foundation

class OpenAIService {
    private let endpointUrl = "https://api.openai.com/v1/chat/completions"
    private let modelsEndpointUrl = "https://api.openai.com/v1/models"

    struct Message: Codable {
        let role: ChatRole
        let content: String
    }

    struct Body: Encodable {
        let model: String
        let messages: [Message]
        let stream: Bool
    }

    struct Choice: Decodable {
        let message: Message
    }

    struct Response: Decodable {
        let choices: [Choice]
    }

    struct Model: Codable {
        let id: String
        let object: String
        let created: Int
        let owned_by: String
    }

    struct ModelsResponse: Codable {
        let object: String
        let data: [Model]
    }

    func sendMessage(messages: [ChatMessage], model: String) async -> Response? {
        let openAIMessages = messages.map({ Message(role: $0.role, content: $0.content) })
        let body = Body(model: model, messages: openAIMessages, stream: false)

        guard let url = URL(string: endpointUrl) else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(Constants.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            request.httpBody = try JSONEncoder().encode(body)
            let (data, _) = try await URLSession.shared.data(for: request)
            return try JSONDecoder().decode(Response.self, from: data)
        }
        catch {
            print("Error: \(error)")
            return nil
        }
    }

    func fetchModels() async -> [Model]? {
        guard let url = URL(string: modelsEndpointUrl) else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(Constants.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let response = try JSONDecoder().decode(ModelsResponse.self, from: data)
            return response.data
        }
        catch {
            print("Error fetching models: \(error)")
            return nil
        }
    }

    func sendStreamMessage(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, Error> {
        return AsyncThrowingStream { continuation in
            Task {
                let openAIMessages = messages.map({ Message(role: $0.role, content: $0.content) })
                let body = Body(model: model, messages: openAIMessages, stream: true)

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
                          httpResponse.statusCode == 200
                    else {
                        continuation.finish(throwing: URLError(.badServerResponse))
                        return
                    }

                    for try await line in bytes.lines where line.hasPrefix("data: ") {
                        let data = String(line.dropFirst(6))
                        if data.trimmingCharacters(in: .whitespacesAndNewlines) == "[DONE]" {
                            break
                        }
                        continuation.yield(data)
                    }

                    continuation.finish()
                }
                catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}
