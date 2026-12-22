import Foundation

public struct SecretIdentifier: Hashable, Sendable, CustomStringConvertible {
    public let project: String
    public let environment: String
    public let key: String

    public init(project: String, environment: String = "default", key: String) {
        self.project = project
        self.environment = environment
        self.key = key
    }

    /// Unikalny klucz konta zapisywany w Keychain, np. "taskflow/dev/DATABASE_URL"
    public var accountKey: String {
        "\(project)/\(environment)/\(key)"
    }

    public var description: String {
        accountKey
    }
}

public enum SecretStoreError: Error, Equatable, LocalizedError {
    case invalidInput(String)
    case notFound(SecretIdentifier)
    case encodingFailed
    case keychainError(status: Int32, message: String)

    public var errorDescription: String? {
        switch self {
        case .invalidInput(let reason):
            return "Nieprawidłowe dane wejściowe: \(reason)"
        case .notFound(let id):
            return "Nie znaleziono sekretu: \(id.accountKey)"
        case .encodingFailed:
            return "Nie udało się zakodować lub odkodować wartości sekretu (UTF-8)."
        case .keychainError(let status, let message):
            return "Błąd Keychain (\(status)): \(message)"
        }
    }
}

public protocol SecretStore: Sendable {
    func set(_ value: String, for identifier: SecretIdentifier) async throws
    func get(_ identifier: SecretIdentifier) async throws -> String
    func delete(_ identifier: SecretIdentifier) async throws
    func listIdentifiers(project: String, environment: String?) async throws -> [SecretIdentifier]
}

/// Bezpieczny wątkowo store w pamięci RAM (idealny do testów i dry-run).
public actor InMemorySecretStore: SecretStore {
    private var storage: [SecretIdentifier: String] = [:]

    public init() {}

    public func set(_ value: String, for identifier: SecretIdentifier) async throws {
        try validate(identifier)
        storage[identifier] = value
    }

    public func get(_ identifier: SecretIdentifier) async throws -> String {
        try validate(identifier)
        guard let value = storage[identifier] else {
            throw SecretStoreError.notFound(identifier)
        }
        return value
    }

    public func delete(_ identifier: SecretIdentifier) async throws {
        try validate(identifier)
        guard storage.removeValue(forKey: identifier) != nil else {
            throw SecretStoreError.notFound(identifier)
        }
    }

    public func listIdentifiers(project: String, environment: String?) async throws -> [SecretIdentifier] {
        storage.keys
            .filter { id in
                id.project == project && (environment == nil || id.environment == environment)
            }
            .sorted { $0.accountKey < $1.accountKey }
    }

    private func validate(_ identifier: SecretIdentifier) throws {
        if identifier.project.isEmpty || identifier.environment.isEmpty || identifier.key.isEmpty {
            throw SecretStoreError.invalidInput("project, environment i key nie mogą być puste")
        }
        if identifier.project.contains("/") || identifier.environment.contains("/") || identifier.key.contains("/") {
            throw SecretStoreError.invalidInput("identyfikatory nie mogą zawierać znaku '/'")
        }
    }
}