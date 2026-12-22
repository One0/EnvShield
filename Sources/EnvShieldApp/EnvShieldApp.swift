import AppKit
import EnvShieldCore
import SwiftUI

@MainActor
final class MenuBarViewModel: ObservableObject {
    @Published var isUnlocked = false
    @Published var project = "demo-smoke"
    @Published var environment = "dev"
    @Published var secrets: [SecretIdentifier] = []
    @Published var statusMessage: String?

    private let store = KeychainStore()
    private let auth = AuthService()
    private let clipboard = SecureClipboard()

    func unlock() async {
        do {
            let ok = try await auth.authenticate()
            if ok {
                isUnlocked = true
                statusMessage = "Odblokowano."
                await refresh()
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func lock() {
        isUnlocked = false
        secrets = []
        statusMessage = "Zablokowano."
    }

    func refresh() async {
        guard isUnlocked else { return }
        do {
            secrets = try await store.listIdentifiers(
                project: project.trimmingCharacters(in: .whitespaces),
                environment: environment.isEmpty ? nil : environment.trimmingCharacters(in: .whitespaces)
            )
            if secrets.isEmpty {
                statusMessage = "Brak sekretów dla wybranego filtra."
            } else {
                statusMessage = nil
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func copy(_ id: SecretIdentifier) async {
        guard isUnlocked else { return }
        do {
            let value = try await store.get(id)
            clipboard.copySecret(value, clearAfter: 15)
            statusMessage = "Skopiowano \(id.key) (zniknie za 15 s)."
        } catch {
            statusMessage = error.localizedDescription
        }
    }
}

@main
struct EnvShieldApp: App {
    @StateObject private var viewModel = MenuBarViewModel()

    var body: some Scene {
        MenuBarExtra("EnvShield", systemImage: viewModel.isUnlocked ? "lock.open.shield" : "lock.shield") {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("EnvShield")
                        .font(.headline)
                    Spacer()
                    if viewModel.isUnlocked {
                        Button("Zablokuj") { viewModel.lock() }
                    }
                }

                Divider()

                if !viewModel.isUnlocked {
                    Button {
                        Task { await viewModel.unlock() }
                    } label: {
                        Label("Odblokuj Touch ID", systemImage: "touchid")
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    HStack {
                        TextField("Projekt", text: $viewModel.project)
                            .textFieldStyle(.roundedBorder)
                        TextField("Env", text: $viewModel.environment)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 70)
                        Button("Odśwież") {
                            Task { await viewModel.refresh() }
                        }
                    }

                    if !viewModel.secrets.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(viewModel.secrets, id: \.accountKey) { id in
                                HStack {
                                    Text(id.key)
                                        .font(.system(.body, design: .monospaced))
                                    Spacer()
                                    Button {
                                        Task { await viewModel.copy(id) }
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                    }
                                    .help("Kopiuj do schowka (15 s)")
                                }
                            }
                        }
                    }
                }

                if let status = viewModel.statusMessage {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Divider()

                Button("Zakończ") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
            }
            .padding(12)
            .frame(width: 280)
        }
        .menuBarExtraStyle(.window)
    }
}
