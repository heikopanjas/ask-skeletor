import Foundation

protocol ChatServiceProtocol {
    func fetchModels() async -> [String]?
    func sendStreamMessage(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, Error>
}


