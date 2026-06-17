import Foundation

nonisolated enum APIKeyProvider: String, Sendable, CaseIterable, Identifiable {
    case openai
    case anthropic

    var id: String {
        return rawValue
    }

    var displayName: String {
        switch self {
            case .openai:
                return "OpenAI"
            case .anthropic:
                return "Anthropic"
        }
    }

    var keychainService: String {
        return "com.panjas.AskSkeletor.keys.\(rawValue).apiKey"
    }

    var placeholder: String {
        switch self {
            case .openai:
                return "sk-..."
            case .anthropic:
                return "sk-ant-..."
        }
    }

    var hint: String {
        switch self {
            case .openai:
                return "Your OpenAI API key is stored securely in the macOS Keychain and used for model listing and chat requests."
            case .anthropic:
                return "Your Anthropic API key is stored securely in the macOS Keychain and used for model listing and chat requests."
        }
    }
}

enum APIKeyError: Error, Sendable {
    case missingKey(provider: Provider)
}

nonisolated enum ProviderAPIKeyStore {
    nonisolated static let keychainAccount = "ask-skeletor"
    nonisolated static let keysDidChangeNotification = Notification.Name("AskSkeletor.apiKeysDidChange")

    nonisolated static func load(provider: APIKeyProvider) throws -> String? {
        return try KeychainStore.readGenericPassword(service: provider.keychainService, account: keychainAccount)
    }

    nonisolated static func save(provider: APIKeyProvider, value: String) throws {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            try delete(provider: provider)
            return
        }
        try KeychainStore.saveGenericPassword(service: provider.keychainService, account: keychainAccount, value: trimmed)
    }

    nonisolated static func delete(provider: APIKeyProvider) throws {
        try KeychainStore.deleteGenericPassword(service: provider.keychainService, account: keychainAccount)
    }

    nonisolated static func hasKey(provider: APIKeyProvider) throws -> Bool {
        if try load(provider: provider) != nil {
            return true
        }
        return false
    }

    nonisolated static func requiredAPIKey(for provider: Provider) throws -> String {
        guard let apiKeyProvider = provider.apiKeyProvider else {
            throw APIKeyError.missingKey(provider: provider)
        }
        guard let apiKey = try load(provider: apiKeyProvider) else {
            throw APIKeyError.missingKey(provider: provider)
        }
        return apiKey
    }
}

extension Provider {
    nonisolated var apiKeyProvider: APIKeyProvider? {
        switch self {
            case .openai:
                return .openai
            case .anthropic:
                return .anthropic
            case .mistral:
                return nil
        }
    }
}
