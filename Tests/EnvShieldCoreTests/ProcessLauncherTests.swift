import Testing
@testable import EnvShieldCore

@Suite("ProcessLauncher Tests")
struct ProcessLauncherTests {
    @Test("Secrets override base environment variables for matching project and env")
    func mergesEnvironmentCorrectly() async throws {
        let store = InMemorySecretStore()
        try await store.set("secret-db", for: SecretIdentifier(project: "demo", environment: "dev", key: "DB_URL"))
        try await store.set("prod-db", for: SecretIdentifier(project: "demo", environment: "prod", key: "DB_URL"))
        try await store.set("new-token", for: SecretIdentifier(project: "demo", environment: "dev", key: "API_TOKEN"))

        let launcher = ProcessLauncher()
        let base = ["PATH": "/usr/bin", "DB_URL": "old-local-db"]
        let merged = try await launcher.buildEnvironment(
            base: base,
            project: "demo",
            environment: "dev",
            store: store
        )

        #expect(merged["PATH"] == "/usr/bin")
        #expect(merged["DB_URL"] == "secret-db")
        #expect(merged["API_TOKEN"] == "new-token")
    }

    @Test("Empty command throws emptyCommand error")
    func emptyCommandThrows() async {
        let store = InMemorySecretStore()
        let launcher = ProcessLauncher()

        await #expect(throws: ProcessLauncherError.self) {
            try await launcher.run(command: [], project: "demo", environment: "dev", store: store)
        }
    }
}