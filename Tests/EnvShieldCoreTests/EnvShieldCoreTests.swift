import Testing
@testable import EnvShieldCore

@Test func versionIsNotEmpty() {
    #expect(!EnvShieldInfo.version.isEmpty)
}