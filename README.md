# EnvShield

Native macOS secret manager and `.env` launcher backed by macOS Keychain and Touch ID.

## Status
Work in progress — Milestone 0 (repository & core package setup).

## Planned Features
- **Encrypted Storage:** Secrets stored in macOS Keychain (no plaintext `.env` files on disk).
- **Touch ID Protection:** Biometric unlock via `LocalAuthentication`.
- **In-Memory Injection (CLI):** Run commands with secrets injected only into the child process (`envshield run`).
- **Menu Bar App:** Quick profile switching and auto-clearing concealed clipboard copies.
- **Unprotected `.env` Watcher:** Local `FSEvents` alerts for ignored or exposed secret files.

## Development
```bash
swift build
swift test
swift run envshield
```

## License

Licensed under the Apache License, Version 2.0. See [NOTICE](NOTICE).