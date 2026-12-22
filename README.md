# EnvShield

![CI](https://github.com/One0/EnvShield/actions/workflows/ci.yml/badge.svg)
![Swift](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![Platform](https://img.shields.io/badge/platform-macOS-black?logo=apple)
![License](https://img.shields.io/badge/license-Apache%202.0-blue)

Native macOS secret manager and `.env` launcher built in **Swift 6**, backed by **macOS Keychain**, **Touch ID**, and an in-memory CLI injector.

## Architecture

- **`Sources/EnvShieldCore`** — Pure domain library with strict concurrency:
  - `SecretStore` protocol + `KeychainStore` (`Security.framework`) + `InMemorySecretStore` (`actor` for tests)
  - `ProcessLauncher` — merges secrets into child process memory (`envshield run`)
  - `EnvFileScanner` — detects `.env` / `.env.*` files not covered by `.gitignore`
- **`Sources/envshield-cli`** — Zero-dependency CLI (`set`, `get`, `list`, `delete`, `run`)
- **`Sources/EnvShieldApp`** — Native SwiftUI `MenuBarExtra` app with `LocalAuthentication` (Touch ID) and concealed, auto-clearing clipboard (`15s`)
- **`Tests/EnvShieldCoreTests`** — Automated test suite using **Swift Testing**
- **`docs/THREAT_MODEL.md`** — Security boundaries, mitigations, and residual risks

## Quick Start

```bash
# Build & test
swift build
swift test

# Store a secret (reads from hidden prompt or stdin)
echo "dev-secret-value" | swift run envshield set myproject API_KEY --env dev

# List secret identifiers (values are never printed)
swift run envshield list myproject --env dev

# Run a command with secrets injected into memory only
swift run envshield run myproject --env dev -- /bin/sh -c 'echo "$API_KEY"'

# Launch the Menu Bar app
swift run EnvShieldApp
```

See docs/THREAT_MODEL.md for details on Keychain accessibility, clipboard handling, and residual risks.

## License

Apache 2.0
