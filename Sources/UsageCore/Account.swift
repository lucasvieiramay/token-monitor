import Foundation
import CryptoKit

public struct Account: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var configDir: String

    public init(id: UUID = UUID(), name: String, configDir: String, home: String = NSHomeDirectory()) {
        self.id = id
        self.name = name
        self.configDir = Account.normalize(configDir, home: home)
    }

    public var keychainService: String { Account.keychainService(forConfigDir: configDir) }

    public static func normalize(_ path: String, home: String = NSHomeDirectory()) -> String {
        var p = path.trimmingCharacters(in: .whitespacesAndNewlines)
        if p == "~" { p = home } else if p.hasPrefix("~/") { p = home + p.dropFirst(1) }
        while p.count > 1 && p.hasSuffix("/") { p.removeLast() }
        return p
    }

    /// Mesmo nome que o Claude Code usa no Keychain: a pasta padrão (~/.claude) não tem
    /// sufixo; qualquer outra (CLAUDE_CONFIG_DIR) ganha os 8 primeiros hex do sha256 do caminho.
    public static func keychainService(forConfigDir dir: String, home: String = NSHomeDirectory()) -> String {
        let path = normalize(dir, home: home)
        if path == normalize(home, home: home) + "/.claude" { return "Claude Code-credentials" }
        let digest = SHA256.hash(data: Data(path.utf8))
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return "Claude Code-credentials-" + hex.prefix(8)
    }
}
