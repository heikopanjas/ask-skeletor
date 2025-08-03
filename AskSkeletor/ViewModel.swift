import SwiftUI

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

@Observable class ViewModel {
    var models: [String] = ["gpt-4.1"]
    var currentModel: String = "gpt-4.1"
    var messages: [ChatMessage] = [ChatMessage(id: UUID().uuidString, role: .system, content: systemMessage, creationDate: Date())]
    var currentQuestion: String = ""

    struct StreamContent: Codable {
        let content: String
    }

    struct StreamChoice: Codable {
        let delta: StreamContent
    }

    struct StreamCompletionResponse: Codable {
        let id: String
        let choices: [StreamChoice]
    }

    static private let systemMessage =
    "You're a helpful assistant named Skeletor. Provide clear and thorough answers but be concise. Let's work this out in a step by step way to be sure we have the right answer."
    private var openAIService = OpenAIService()

    init() {
        Task {
            await loadAvailableModels()
        }
    }

    private func loadAvailableModels() async {
        if let fetchedModels = await openAIService.fetchModels() {
            await MainActor.run {
                self.models = fetchedModels.map { $0.id }
                // Set default model to first available model if current model is not in the list
                if !self.models.contains(self.currentModel) && !self.models.isEmpty {
                    self.currentModel = self.models.first!
                }
            }
        }
    }

    func sendMessage() {
        guard currentQuestion.isEmpty == false else {
            return
        }
        let newMessage = ChatMessage(id: UUID().uuidString, role: .user, content: currentQuestion, creationDate: Date())
        messages.append(newMessage)
        currentQuestion = ""

        Task {
            do {
                let stream = openAIService.sendStreamMessage(messages: messages, model: currentModel)
                for try await data in stream {
                    let streamResponse = Self.parseStreamData(data)
                    for newMessageResponse in streamResponse {
                        guard let messageContent = newMessageResponse.choices.first?.delta.content else {
                            continue
                        }

                        await MainActor.run {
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
                    }
                }
            }
            catch {
                print("Stream error: \(error)")
            }
        }
    }

    private static func parseStreamData(_ data: String) -> [StreamCompletionResponse] {
        let responseStrings = data.split(separator: "data:").map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) }).filter({ !$0.isEmpty })
        let jsonDecoder = JSONDecoder()
        return responseStrings.compactMap { jsonString in
            guard let jsonData = jsonString.data(using: .utf8),
                  let streamResponse = try? jsonDecoder.decode(StreamCompletionResponse.self, from: jsonData)
            else {
                return nil
            }
            return streamResponse
        }
    }
}
