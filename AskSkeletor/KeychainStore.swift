import Foundation
import Security

nonisolated enum KeychainStore {
    enum KeychainError: Error, Sendable {
        case invalidEncoding
        case operationFailed(status: OSStatus)
    }

    nonisolated static func readGenericPassword(service: String, account: String) throws -> String? {
        var query = baseQuery(service: service, account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        query[kSecUseAuthenticationUI as String] = kSecUseAuthenticationUISkip

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        switch status {
            case errSecSuccess:
                guard let data = item as? Data,
                    let value = String(data: data, encoding: .utf8)
                else {
                    throw KeychainError.invalidEncoding
                }
                let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    return nil
                }
                return trimmed
            case errSecItemNotFound:
                return nil
            case errSecAuthFailed, errSecUserCanceled, errSecInteractionNotAllowed:
                return nil
            default:
                throw KeychainError.operationFailed(status: status)
        }
    }

    nonisolated static func saveGenericPassword(service: String, account: String, value: String) throws {
        try deleteGenericPassword(service: service, account: account)
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.invalidEncoding
        }

        var query = baseQuery(service: service, account: account)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.operationFailed(status: status)
        }
    }

    nonisolated static func deleteGenericPassword(service: String, account: String) throws {
        let query = baseQuery(service: service, account: account)
        SecItemDelete(query as CFDictionary)
    }

    nonisolated private static func baseQuery(service: String, account: String) -> [String: Any] {
        return [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}
