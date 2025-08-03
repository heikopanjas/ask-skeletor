import Foundation

class MistralService: ChatServiceProtocol {
    func fetchModels() async -> [String]? {
        return nil
    }

    func sendStreamMessage(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, Error> {
        return AsyncThrowingStream { continuation in
            Task {
                continuation.finish()
            }
        }
    }
}

