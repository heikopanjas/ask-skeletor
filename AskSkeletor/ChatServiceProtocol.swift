import Foundation

protocol ChatServiceProtocol: Sendable {
    nonisolated func fetchModels() async throws -> [String]
    nonisolated func sendStreamMessage(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, Error>
}
