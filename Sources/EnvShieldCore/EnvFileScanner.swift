import Foundation

public struct EnvFileFinding: Hashable, Sendable {
    public let fileURL: URL
    public let relativePath: String
    public let isIgnoredByGit: Bool

    public init(fileURL: URL, relativePath: String, isIgnoredByGit: Bool) {
        self.fileURL = fileURL
        self.relativePath = relativePath
        self.isIgnoredByGit = isIgnoredByGit
    }
}

public struct EnvFileScanner: Sendable {
    public init() {}

    /// Skanuje katalog w poszukiwaniu plików `.env` i `.env.*` (pomijając `.env.example` i katalog `.git`).
    public func scan(directory: URL) -> [EnvFileFinding] {
        let fileManager = FileManager.default
        let ignoredPatterns = loadGitignorePatterns(in: directory)
        var findings: [EnvFileFinding] = []

        guard let enumerator = fileManager.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsPackageDescendants]
        ) else {
            return []
        }

        let basePath = directory.standardizedFileURL.path

        for case let fileURL as URL in enumerator {
            let name = fileURL.lastPathComponent
            if name == ".git" || name == ".build" || name == "node_modules" {
                enumerator.skipDescendants()
                continue
            }

            guard isSensitiveEnvFileName(name) else { continue }
            guard (try? fileURL.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else {
                continue
            }

            let fullPath = fileURL.standardizedFileURL.path
            let relativePath: String
            if fullPath.hasPrefix(basePath + "/") {
                relativePath = String(fullPath.dropFirst(basePath.count + 1))
            } else {
                relativePath = name
            }

            let ignored = isIgnored(fileName: name, relativePath: relativePath, patterns: ignoredPatterns)
            findings.append(EnvFileFinding(fileURL: fileURL, relativePath: relativePath, isIgnoredByGit: ignored))
        }

        return findings.sorted { $0.relativePath < $1.relativePath }
    }

    private func isSensitiveEnvFileName(_ name: String) -> Bool {
        if name == ".env.example" || name == ".env.sample" || name == ".env.template" {
            return false
        }
        return name == ".env" || name.hasPrefix(".env.")
    }

    private func loadGitignorePatterns(in directory: URL) -> [String] {
        let gitignoreURL = directory.appendingPathComponent(".gitignore")
        guard let content = try? String(contentsOf: gitignoreURL, encoding: .utf8) else {
            return []
        }
        return content
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") && !$0.hasPrefix("!") }
    }

    private func isIgnored(fileName: String, relativePath: String, patterns: [String]) -> Bool {
        for pattern in patterns {
            let cleaned = pattern.hasPrefix("/") ? String(pattern.dropFirst()) : pattern
            if cleaned == fileName || cleaned == relativePath {
                return true
            }
            if cleaned == ".env.*" && fileName.hasPrefix(".env.") {
                return true
            }
            if cleaned == ".env*" && fileName.hasPrefix(".env") {
                return true
            }
        }
        return false
    }
}
