import Testing
@testable import EnvShieldCore

@Suite("SecretStore Contract Tests")
struct SecretStoreTests {
    @Test("Save, read, overwrite and delete secret")
    func crudLifecycle() async throws {
        let store = InMemorySecretStore()
        let id = SecretIdentifier(project: "taskflow", environment: "dev", key: "API_KEY")

        try await store.set("first-secret", for: id)
        #expect(try await store.get(id) == "first-secret")

        try await store.set("updated-secret", for: id)
        #expect(try await store.get(id) == "updated-secret")

        try await store.delete(id)
        await #expect(throws: SecretStoreError.notFound(id)) {
            try await store.get(id)
        }
    }

    @Test("Filter listed secrets by project and environment")
    func listFiltering() async throws {
        let store = InMemorySecretStore()
        let id1 = SecretIdentifier(project: "taskflow", environment: "dev", key: "DB_URL")
        let id2 = SecretIdentifier(project: "taskflow", environment: "prod", key: "DB_URL")
        let id3 = SecretIdentifier(project: "other", environment: "dev", key: "TOKEN")

        try await store.set("a", for: id1)
        try await store.set("b", for: id2)
        try await store.set("c", for: id3)

        let allTaskflow = try await store.listIdentifiers(project: "taskflow", environment: nil)
        #expect(allTaskflow == [id1, id2])

        let onlyDev = try await store.listIdentifiers(project: "taskflow", environment: "dev")
        #expect(onlyDev == [id1])
    }

    @Test("Reject empty segments and slash characters in identifier")
    func validationRejectsBadIdentifiers() async {
        let store = InMemorySecretStore()
        let emptyKey = SecretIdentifier(project: "taskflow", environment: "dev", key: "")
        let slashInProject = SecretIdentifier(project: "task/flow", environment: "dev", key: "KEY")

        await #expect(throws: SecretStoreError.invalidInput("project, environment i key nie mogą być puste")) {
            try await store.set("val", for: emptyKey)
        }
        await #expect(throws: SecretStoreError.invalidInput("identyfikatory nie mogą zawierać znaku '/'")) {
            try await store.set("val", for: slashInProject)
        }
    }
}