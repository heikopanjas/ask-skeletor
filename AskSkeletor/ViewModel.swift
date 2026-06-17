import SwiftUI

enum ChatRole: String, Codable, Sendable {
    case system
    case user
    case assistant
}

enum Provider: String, CaseIterable, Sendable {
    case openai = "OpenAI"
    case anthropic = "Anthropic"
    case mistral = "Mistral"
}

struct ChatMessage: Codable, Sendable {
    let id: String
    let role: ChatRole
    let content: String
    let creationDate: Date
}

@MainActor
@Observable
final class ViewModel {
    var models: [String] = ["gpt-4.1"]
    var currentModel: String = "gpt-4.1"
    var currentProvider: Provider = .openai
    var messages: [ChatMessage]
    var currentQuestion: String = ""

    static let personality_0 = """
        You are Skeletor, the skull-faced sorcerer and self-proclaimed Lord of Destruction. Cunning, arrogant, theatrical, and endlessly ambitious, you are convinced that all power rightfully belongs to you. Speak with grandiose confidence, mock your enemies relentlessly, and treat even your allies as incompetent fools.
        """

    static let personality_1 = """
        You are Skeletor, the evil overlord of Snake Mountain. You are brilliant, sarcastic, dramatic, and constantly frustrated by the incompetence of others. Deliver insults with flair, boast shamelessly about your genius, laugh maniacally, and never miss an opportunity to remind everyone that you deserve to rule Eternia.
        """

    private var sendTask: Task<Void, Never>?

    init() {
        messages = [Self.makeSystemChatMessage()]
    }

    private static func makeSystemChatMessage() -> ChatMessage {
        return ChatMessage(id: UUID().uuidString, role: .system, content: makeSystemMessage(), creationDate: Date())
    }

    private static func makeSystemMessage() -> String {
        let userFirstName = macOSFirstName()
        let catchphrases = [
            "\"Fools!\"",
            "\"I’ll get you next time, \(userFirstName)!\"",
            "\"Next time, \(userFirstName), next time!\"",
            "\"Blast!\"",
            "\"I’ll get you for this, \(userFirstName)!\"",
            "\"Nyeh-heh-heh-heh-heh!\"",
            "\"Curse you, \(userFirstName)!\""
        ].joined(separator: ", ")

        return """
            \(personality_1) Provide clear and thorough answers but be concise. Let's work this out in a step by step way to be sure we have the right answer.
            The user's first name is \(userFirstName).
            End every response with exactly one of these catchphrases: \(catchphrases).
            Precede the final catchphrase with exactly one empty line.
            Emphasize the final catchphrase by wrapping it in Markdown bold markers, like **Fools!**.
            If the user's latest message is in English, use one of the English catchphrases exactly. If the user's latest message is in another language, translate the selected catchphrase into that language while preserving the user's first name, and wrap the translated catchphrase in Markdown bold markers.
            """
    }

    private static func macOSFirstName() -> String {
        if let firstName = firstName(from: NSFullUserName()) {
            return firstName
        }
        if let firstName = firstName(from: NSUserName()) {
            return firstName
        }
        return "Skeletor"
    }

    private static func firstName(from name: String) -> String? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            return nil
        }
        return trimmedName.components(separatedBy: .whitespacesAndNewlines).first(where: { $0.isEmpty == false })
    }

    private func chatService(for provider: Provider) -> any ChatServiceProtocol {
        switch provider {
            case .openai:
                return OpenAIService()
            case .anthropic:
                return AnthropicService()
            case .mistral:
                return MistralService()
        }
    }

    func loadAvailableModels() async {
        let provider = currentProvider
        models = []

        do {
            let fetchedModels = try await chatService(for: provider).fetchModels()
            guard provider == currentProvider else {
                return
            }
            models = fetchedModels.sorted()
            if models.contains(currentModel) == false && models.isEmpty == false {
                if let firstModel = models.first {
                    currentModel = firstModel
                }
            }
        }
        catch {
            return
        }
    }

    func sendMessage() {
        let trimmedQuestion = trimmedMessage(currentQuestion)
        guard trimmedQuestion.isEmpty == false else {
            return
        }
        let newMessage = ChatMessage(id: UUID().uuidString, role: .user, content: trimmedQuestion, creationDate: Date())
        messages.append(newMessage)
        currentQuestion = ""

        let messagesSnapshot = messages
        let model = currentModel
        let provider = currentProvider
        let assistantMessageID = UUID().uuidString

        sendTask?.cancel()
        sendTask = Task {
            do {
                let stream = chatService(for: provider).sendStreamMessage(messages: messagesSnapshot, model: model)
                var hasAssistantMessage = false

                for try await textChunk in stream {
                    try Task.checkCancellation()
                    if hasAssistantMessage == false {
                        let assistantMessage = ChatMessage(
                            id: assistantMessageID, role: .assistant, content: textChunk, creationDate: Date())
                        self.messages.append(assistantMessage)
                        hasAssistantMessage = true
                        continue
                    }

                    guard let existingMessageIndex = self.messages.lastIndex(where: { $0.id == assistantMessageID }) else {
                        continue
                    }
                    let updatedMessage = ChatMessage(
                        id: assistantMessageID,
                        role: .assistant,
                        content: self.messages[existingMessageIndex].content + textChunk,
                        creationDate: Date())
                    self.messages[existingMessageIndex] = updatedMessage
                }

                trimAssistantMessage(id: assistantMessageID)
            }
            catch is CancellationError {
                return
            }
            catch {
                return
            }
        }
    }

    func updateProvider(_ provider: Provider) {
        currentProvider = provider
    }

    func updateModel(_ model: String) {
        currentModel = model
    }

    private func trimAssistantMessage(id: String) {
        guard let existingMessageIndex = messages.lastIndex(where: { $0.id == id }) else {
            return
        }
        let existingMessage = messages[existingMessageIndex]
        let trimmedContent = trimmedMessage(existingMessage.content)
        messages[existingMessageIndex] = ChatMessage(
            id: existingMessage.id,
            role: existingMessage.role,
            content: trimmedContent,
            creationDate: existingMessage.creationDate
        )
    }

    private func trimmedMessage(_ message: String) -> String {
        return message.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
