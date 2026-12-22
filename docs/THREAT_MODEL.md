# EnvShield Threat Model

## Scope
EnvShield is a local macOS developer secret manager consisting of:
- `EnvShieldCore` (Keychain storage, process environment injection, `.env` exposure scanner)
- `envshield` CLI (secret CRUD and in-memory child process execution)
- `EnvShieldApp` (SwiftUI Menu Bar app with Touch ID and auto-clearing concealed clipboard)

## Protected Assets
- API keys, tokens, database credentials, and local development secrets stored per `project/environment/key`.

## Mitigations in Place
1. **No plaintext secrets on disk:** Secrets are stored in macOS Keychain (`kSecClassGenericPassword`) using `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, keeping them local to the unlocked device without iCloud sync.
2. **In-memory injection only:** `envshield run` injects secrets solely into the child process environment via `Process`, avoiding `.env` files on disk.
3. **Biometric gating in UI:** `EnvShieldApp` gates listing and copying behind `LAContext` (`.deviceOwnerAuthentication`: Touch ID / system password).
4. **Concealed, auto-clearing clipboard:** Copied secrets set `org.nspasteboard.ConcealedType` and are cleared after 15 seconds if `NSPasteboard.changeCount` has not changed.
5. **Shell history avoidance:** `envshield set` reads from `getpass` (hidden terminal prompt) or `stdin` instead of CLI arguments.
6. **Exposed `.env` detection:** `EnvFileScanner` flags `.env` and `.env.*` files (excluding example/template files) that are not covered by `.gitignore`.

## Out of Scope / Residual Risks
- A compromised local user session or malicious process running under the same UID can inspect child process environments or call Keychain items without additional app-bundle entitlements/ACLs.
- CLI `envshield get` prints secrets to stdout by design; avoid piping stdout to logs or files.
- `EnvFileScanner` uses lightweight `.gitignore` pattern matching rather than invoking `git check-ignore`, so complex nested rules may require full Git verification.
