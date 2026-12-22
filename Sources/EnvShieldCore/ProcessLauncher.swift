import Foundation

public enum ProcessLauncherError: Error, LocalizedError {
    case emptyCommand
    case launchFailed(String)

    public var errorDescription: String? {
        switch self {
        case .emptyCommand:
            return "Nie podano polecenia do uruchomienia po '--'."
        case .launchFailed(let reason):
            return "Nie udało się uruchomić procesu: \(reason)"
        }
    }
}

public struct ProcessLauncher: Sendable {
    public init() {}

    /// Łączy bazowe środowisko ze zmiennymi z SecretStore (sekrety nadpisują istniejące klucze).
    public func buildEnvironment(
        base: [String: String] = ProcessInfo.processInfo.environment,
        project: String,
        environment: String,
        store: any SecretStore
    ) async throws -> [String: String] {
        var merged = base
        let identifiers = try await store.listIdentifiers(project: project, environment: environment)
        for id in identifiers {
            let value = try await store.get(id)
            merged[id.key] = value
        }
        return merged
    }

    /// Uruchamia polecenie w procesie potomnym i zwraca jego kod wyjścia.
    public func run(
        command: [String],
        project: String,
        environment: String,
        store: any SecretStore
    ) async throws -> Int32 {
        guard let executable = command.first, !executable.isEmpty else {
            throw ProcessLauncherError.emptyCommand
        }

        let mergedEnv = try await buildEnvironment(
            project: project,
            environment: environment,
            store: store
        )

        let process = Process()
        // Używamy /usr/bin/env, aby poprawnie rozwiązać nazwy komend z PATH (np. python3, node, env)
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = command
        process.environment = mergedEnv
        process.standardInput = FileHandle.standardInput
        process.standardOutput = FileHandle.standardOutput
        process.standardError = FileHandle.standardError

        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        } catch {
            throw ProcessLauncherError.launchFailed(error.localizedDescription)
        }
    }
}