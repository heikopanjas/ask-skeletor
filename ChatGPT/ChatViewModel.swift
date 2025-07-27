import Foundation

enum ChatRole: String, Codable {
    case system
    case user
    case assistant
}

struct ChatMessage: Codable {
    let id: String
    let role: ChatRole
    let content: String
    let creationDate: Date
}

struct ChatStreamContent: Codable {
    let content: String
}

struct ChatStreamChoice: Codable {
    let delta: ChatStreamContent
}

struct ChatStreamCompletionResponse: Codable {
    let id: String
    let choices: [ChatStreamChoice]
}

@Observable class ChatViewModel {
    var messages: [ChatMessage] = [ChatMessage(id: UUID().uuidString, role: .system, content: systemMessage, creationDate: Date())]
    var currentQuestion: String = ""

    static private let systemMessage =
        "You're a helpful assistant named ChatGPT. Provide clear and thorough answers but be concise. Let's work this out in a step by step way to be sure we have the right answer."
    private var openAIService = OpenAIService()

    func sendMessage() {
        guard currentQuestion.isEmpty == false else {
            return
        }
        let newMessage = ChatMessage(id: UUID().uuidString, role: .user, content: currentQuestion, creationDate: Date())
        messages.append(newMessage)
        currentQuestion = ""
        openAIService.sendStreamMessage(messages: messages).responseStreamString { [weak self] stream in
            guard let self = self else {
                return
            }
            switch stream.event {
                case .stream(let response):
                    switch response {
                        case .success(let string):
                            let streamResponse = Self.parseStreamData(string)
                            streamResponse.forEach { newMessageResponse in
                                guard let messageContent = newMessageResponse.choices.first?.delta.content else {
                                    return
                                }
                                guard let existingMessageIndex = self.messages.lastIndex(where: { $0.id == newMessageResponse.id }) else {
                                    let newMessage = ChatMessage(
                                        id: newMessageResponse.id, role: .assistant, content: messageContent, creationDate: Date())
                                    self.messages.append(newMessage)
                                    return
                                }
                                let newMessage = ChatMessage(
                                    id: newMessageResponse.id, role: .assistant,
                                    content: self.messages[existingMessageIndex].content + messageContent,
                                    creationDate: Date())
                                self.messages[existingMessageIndex] = newMessage
                            }
                        case .failure(_):
                            print("FAILED")
                    }
                case .complete(_):
                    return
            }
        }
    }

    private static func parseStreamData(_ data: String) -> [ChatStreamCompletionResponse] {
        let responseStrings = data.split(separator: "data:").map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) }).filter({ !$0.isEmpty })
        let jsonDecoder = JSONDecoder()
        return responseStrings.compactMap { jsonString in
            guard let jsonData = jsonString.data(using: .utf8),
                let streamResponse = try? jsonDecoder.decode(ChatStreamCompletionResponse.self, from: jsonData)
            else {
                return nil
            }
            return streamResponse
        }
    }
}
