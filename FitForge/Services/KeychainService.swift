import Foundation
import Security

enum KeychainError: LocalizedError, Equatable {
    case encodingFailed
    case decodingFailed
    case unexpectedStatus(OSStatus)

    var errorDescription: String? {
        switch self {
        case .encodingFailed:
            return "Unable to encode security configuration."
        case .decodingFailed:
            return "Stored security configuration could not be read safely."
        case .unexpectedStatus(let status):
            return "Keychain operation failed with status \(status)."
        }
    }
}

protocol KeychainServicing {
    func loadSecurityConfig() throws -> SecurityConfig?
    func saveSecurityConfig(_ config: SecurityConfig) throws
    func deleteSecurityConfig() throws
}

/// Keychain wrapper storing FitForge credential verifiers and lockout metadata.
/// Distinguishes `errSecItemNotFound` (fresh install) from genuine Keychain errors so the app fails securely.
final class KeychainService: KeychainServicing {
    private let service: String
    private let account: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(
        service: String = AppConstants.keychainService,
        account: String = AppConstants.securityConfigKeychainAccount
    ) {
        self.service = service
        self.account = account
    }

    func loadSecurityConfig() throws -> SecurityConfig? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess else {
            throw KeychainError.unexpectedStatus(status)
        }

        guard let data = item as? Data else {
            throw KeychainError.decodingFailed
        }

        do {
            return try decoder.decode(SecurityConfig.self, from: data)
        } catch {
            throw KeychainError.decodingFailed
        }
    }

    func saveSecurityConfig(_ config: SecurityConfig) throws {
        let data: Data
        do {
            data = try encoder.encode(config)
        } catch {
            throw KeychainError.encodingFailed
        }

        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let attributesToUpdate: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(baseQuery as CFDictionary, attributesToUpdate as CFDictionary)

        if updateStatus == errSecSuccess {
            return
        }

        if updateStatus == errSecItemNotFound {
            var addQuery = baseQuery
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw KeychainError.unexpectedStatus(addStatus)
            }
            return
        }

        throw KeychainError.unexpectedStatus(updateStatus)
    }

    func deleteSecurityConfig() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }
}
