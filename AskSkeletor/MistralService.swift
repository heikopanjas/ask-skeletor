import Foundation

nonisolated struct MistralService: ChatServiceProtocol, Sendable {
    nonisolated func fetchModels() async throws -> [String] {
        return []
    }

    nonisolated func sendStreamMessage(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, Error> {
        let (stream, continuation) = AsyncThrowingStream<String, Error>.makeStream()
        continuation.finish()
        return stream
    }
}
