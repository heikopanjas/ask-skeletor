import Alamofire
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
        let headers: HTTPHeaders = [
            "Authorization": "Bearer \(Constants.apiKey)"
        ]
        return try? await AF.request(endpointUrl, method: .post, parameters: body, encoder: .json, headers: headers)
            .serializingDecodable(Response.self)
            .value
    }

    func sendStreamMessage(messages: [ChatMessage]) -> DataStreamRequest {
        let openAIMessages = messages.map({ Message(role: $0.role, content: $0.content) })
        let body = Body(model: "gpt-4o-2024-05-13", messages: openAIMessages, stream: true)
        let headers: HTTPHeaders = [
            "Authorization": "Bearer \(Constants.apiKey)"
        ]
        return AF.streamRequest(endpointUrl, method: .post, parameters: body, encoder: .json, headers: headers)
    }
}
