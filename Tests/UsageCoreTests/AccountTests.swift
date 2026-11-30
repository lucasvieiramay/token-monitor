import Testing
import Foundation
@testable import UsageCore

@Suite struct AccountTests {
    @Test func defaultDirUsesBareService() {
        #expect(Account.keychainService(forConfigDir: "/Users/test/.claude", home: "/Users/test") == "Claude Code-credentials")
    }
    @Test func customDirUsesHashSuffix() {
        #expect(Account.keychainService(forConfigDir: "/Users/test/.claude-work", home: "/Users/test") == "Claude Code-credentials-03abf0ee")
    }
    @Test func normalizeExpandsTildeAndTrimsSlash() {
        #expect(Account.normalize("~/.claude-work/", home: "/Users/test") == "/Users/test/.claude-work")
        #expect(Account.normalize("  /Users/test/.claude  ", home: "/Users/test") == "/Users/test/.claude")
    }
    @Test func initNormalizesConfigDir() {
        let a = Account(name: "Work", configDir: "~/.claude-work/", home: "/Users/test")
        #expect(a.configDir == "/Users/test/.claude-work")
    }
}
