# Contributing to EnvShield

Thanks for your interest in contributing to EnvShield.

## Prerequisites
- macOS 15 or newer
- Swift 6.0+ (`swift --version`)

## Development Workflow
1. Fork the repository and create a branch from `main` (e.g., `feat/scan-cli-command`).
2. Keep domain logic inside `Sources/EnvShieldCore` and UI/CLI layers thin.
3. Add or update tests in `Tests/EnvShieldCoreTests` using **Swift Testing**.
4. Verify locally before opening a PR:
   ```bash
   swift build
   swift test
   ```
5. Commit using Conventional Commits (feat:, fix:, docs:, chore:, test:).

## Security Guidelines
- Never commit real secrets, tokens, or .env files.
- Never log secret values to stdout/stderr or store them in plaintext on disk.
- Update docs/THREAT_MODEL.md if your change alters security boundaries.
