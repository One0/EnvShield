import Foundation
import Security

public actor KeychainStore: SecretStore {
    public let service: String

    public init(service: String = "com.one0.envshield") {
        self.service = service
    }

    public func set(_ value: String, for identifier: SecretIdentifier) async throws {
        try validate(identifier)
        guard let data = value.data(using: .utf8) else {
            throw SecretStoreError.encodingFailed
        }

        let query = baseQuery(for: identifier)
        let attributesToUpdate: [String: Any] = [
            kSecValueData as String: data
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributesToUpdate as CFDictionary)

        if updateStatus == errSecSuccess {
            return
        }

        if updateStatus == errSecItemNotFound {
            var newItem = query
            newItem[kSecValueData as String] = data
            newItem[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

            let addStatus = SecItemAdd(newItem as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw mapError(addStatus)
            }
            return
        }

        throw mapError(updateStatus)
    }

    public func get(_ identifier: SecretIdentifier) async throws -> String {
        try validate(identifier)

        var query = baseQuery(for: identifier)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound {
            throw SecretStoreError.notFound(identifier)
        }
        guard status == errSecSuccess else {
            throw mapError(status)
        }
        guard let data = result as? Data, let value = String(data: data, encoding: .utf8) else {
            throw SecretStoreError.encodingFailed
        }
        return value
    }

    public func delete(_ identifier: SecretIdentifier) async throws {
        try validate(identifier)

        let query = baseQuery(for: identifier)
        let status = SecItemDelete(query as CFDictionary)

        if status == errSecItemNotFound {
            throw SecretStoreError.notFound(identifier)
        }
        guard status == errSecSuccess else {
            throw mapError(status)
        }
    }

    public func listIdentifiers(project: String, environment: String?) async throws -> [SecretIdentifier] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound {
            return []
        }
        guard status == errSecSuccess else {
            throw mapError(status)
        }
        guard let items = result as? [[String: Any]] else {
            return []
        }

        return items.compactMap { item -> SecretIdentifier? in
            guard let account = item[kSecAttrAccount as String] as? String else {
                return nil
            }
            let parts = account.split(separator: "/", maxSplits: 2).map(String.init)
            guard parts.count == 3 else { return nil }
            let id = SecretIdentifier(project: parts[0], environment: parts[1], key: parts[2])
            if id.project != project { return nil }
            if let environment, id.environment != environment { return nil }
            return id
        }
        .sorted { $0.accountKey < $1.accountKey }
    }

    // MARK: - Helpers

    private func baseQuery(for identifier: SecretIdentifier) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: identifier.accountKey
        ]
    }

    private func validate(_ identifier: SecretIdentifier) throws {
        if identifier.project.isEmpty || identifier.environment.isEmpty || identifier.key.isEmpty {
            throw SecretStoreError.invalidInput("project, environment i key nie mogą być puste")
        }
        if identifier.project.contains("/") || identifier.environment.contains("/") || identifier.key.contains("/") {
            throw SecretStoreError.invalidInput("identyfikatory nie mogą zawierać znaku '/'")
        }
    }

    private func mapError(_ status: OSStatus) -> SecretStoreError {
        let message = (SecCopyErrorMessageString(status, nil) as String?) ?? "Nieznany błąd"
        return .keychainError(status: status, message: message)
    }
}