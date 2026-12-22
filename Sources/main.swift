import Darwin
import EnvShieldCore
import Foundation

struct CLIError: Error, LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

func printUsage() {
    print("""
    EnvShield CLI v\(EnvShieldInfo.version)

    Użycie:
      envshield set <project> <key> [--env <name>]     Zapisuje sekret (bezpieczny prompt lub stdin)
      envshield get <project> <key> [--env <name>]     Odczytuje wartość sekretu
      envshield delete <project> <key> [--env <name>]  Usuwa sekret z Keychain
      envshield list <project> [--env <name>]          Wyświetla listę kluczy (bez wartości)
      envshield run <project> [--env <name>] -- <cmd>  Uruchamia komendę z sekretami w pamięci
      envshield version                                Wyświetla wersję
      envshield help                                   Wyświetla tę pomoc
    """)
}

func extractEnvFlag(from args: [String]) throws -> (env: String, remaining: [String]) {
    var env = "default"
    var remaining: [String] = []
    var i = 0

    while i < args.count {
        if args[i] == "--env" {
            guard i + 1 < args.count else {
                throw CLIError(message: "Brak wartości po fladze --env.")
            }
            env = args[i + 1]
            i += 2
        } else {
            remaining.append(args[i])
            i += 1
        }
    }
    return (env, remaining)
}

func readSecretValue(prompt: String) throws -> String {
    if isatty(STDIN_FILENO) == 1 {
        guard let cString = getpass(prompt) else {
            throw CLIError(message: "Nie udało się odczytać sekretu z terminala.")
        }
        return String(cString: cString)
    } else {
        let data = FileHandle.standardInput.readDataToEndOfFile()
        guard let raw = String(data: data, encoding: .utf8) else {
            throw CLIError(message: "Nieprawidłowe kodowanie UTF-8 na stdin.")
        }
        // Usuwamy wyłącznie końcowy znak nowej linii dodawany przez `echo`
        return raw.hasSuffix("\n") ? String(raw.dropLast()) : raw
    }
}

func runCLI() async throws -> Int32 {
    let args = Array(CommandLine.arguments.dropFirst())
    guard let command = args.first else {
        printUsage()
        return 0
    }

    let store = KeychainStore()
    let rest = Array(args.dropFirst())

    switch command {
    case "version", "--version", "-v":
        print("EnvShield CLI v\(EnvShieldInfo.version)")
        return 0

    case "help", "--help", "-h":
        printUsage()
        return 0

    case "set":
        let (env, pos) = try extractEnvFlag(from: rest)
        guard pos.count == 2 else {
            throw CLIError(message: "Użycie: envshield set <project> <key> [--env <name>]")
        }
        let id = SecretIdentifier(project: pos[0], environment: env, key: pos[1])
        let value = try readSecretValue(prompt: "Wartość dla \(id.accountKey): ")
        try await store.set(value, for: id)
        print("Zapisano: \(id.accountKey)")
        return 0

    case "get":
        let (env, pos) = try extractEnvFlag(from: rest)
        guard pos.count == 2 else {
            throw CLIError(message: "Użycie: envshield get <project> <key> [--env <name>]")
        }
        let id = SecretIdentifier(project: pos[0], environment: env, key: pos[1])
        let value = try await store.get(id)
        print(value)
        return 0

    case "delete":
        let (env, pos) = try extractEnvFlag(from: rest)
        guard pos.count == 2 else {
            throw CLIError(message: "Użycie: envshield delete <project> <key> [--env <name>]")
        }
        let id = SecretIdentifier(project: pos[0], environment: env, key: pos[1])
        try await store.delete(id)
        print("Usunięto: \(id.accountKey)")
        return 0

    case "list":
        let (env, pos) = try extractEnvFlag(from: rest)
        let filterEnv: String? = rest.contains("--env") ? env : nil
        guard pos.count == 1 else {
            throw CLIError(message: "Użycie: envshield list <project> [--env <name>]")
        }
        let ids = try await store.listIdentifiers(project: pos[0], environment: filterEnv)
        if ids.isEmpty {
            print("Brak sekretów dla projektu '\(pos[0])'.")
        } else {
            for id in ids {
                print(id.accountKey)
            }
        }
        return 0

    case "run":
        guard let separatorIndex = rest.firstIndex(of: "--") else {
            throw CLIError(message: "Użycie: envshield run <project> [--env <name>] -- <command...>")
        }
        let header = Array(rest[..<separatorIndex])
        let targetCommand = Array(rest[(separatorIndex + 1)...])
        let (env, pos) = try extractEnvFlag(from: header)
        guard pos.count == 1 else {
            throw CLIError(message: "Użycie: envshield run <project> [--env <name>] -- <command...>")
        }
        let launcher = ProcessLauncher()
        return try await launcher.run(
            command: targetCommand,
            project: pos[0],
            environment: env,
            store: store
        )

    default:
        throw CLIError(message: "Nieznane polecenie: \(command). Użyj 'envshield help'.")
    }
}

do {
    let code = try await runCLI()
    exit(code)
} catch {
    fputs("Błąd: \(error.localizedDescription)\n", stderr)
    exit(1)
}