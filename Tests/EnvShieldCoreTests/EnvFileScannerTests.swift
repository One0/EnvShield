import Foundation
import Testing
@testable import EnvShieldCore

@Suite("EnvFileScanner Tests")
struct EnvFileScannerTests {
    @Test("Detects unprotected .env files and respects .gitignore")
    func detectsIgnoredAndExposedFiles() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("envshield-scan-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        try ".env\n".write(to: tempDir.appendingPathComponent(".gitignore"), atomically: true, encoding: .utf8)
        try "A=1\n".write(to: tempDir.appendingPathComponent(".env"), atomically: true, encoding: .utf8)
        try "B=2\n".write(to: tempDir.appendingPathComponent(".env.local"), atomically: true, encoding: .utf8)
        try "C=3\n".write(to: tempDir.appendingPathComponent(".env.example"), atomically: true, encoding: .utf8)

        let findings = EnvFileScanner().scan(directory: tempDir)
        #expect(findings.count == 2)

        let envFinding = findings.first { $0.relativePath == ".env" }
        let localFinding = findings.first { $0.relativePath == ".env.local" }
        #expect(envFinding?.isIgnoredByGit == true)
        #expect(localFinding?.isIgnoredByGit == false)
    }
}
