import Foundation

public struct OAuthCredential: Equatable, Sendable {
    public let accessToken: String
    public let expiresAt: Date?
    public init(accessToken: String, expiresAt: Date?) { self.accessToken = accessToken; self.expiresAt = expiresAt }
    public func isExpired(now: Date) -> Bool {
        guard let expiresAt else { return false }
        return expiresAt <= now
    }
}

public enum CredentialError: Error, Equatable {
    case notFound
    case loggedOut
    case malformed
    case readFailed(Int32)
}

public enum CredentialParser {
    public static func parse(_ data: Data) throws -> OAuthCredential {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = root["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String else {
            throw CredentialError.malformed
        }
        // Claude Code keeps the item with empty tokens after a logout.
        if token.isEmpty { throw CredentialError.loggedOut }
        let expiresAt = (oauth["expiresAt"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
        return OAuthCredential(accessToken: token, expiresAt: expiresAt)
    }
}

public protocol CredentialReading: Sendable {
    func readCredential(service: String) async throws -> OAuthCredential
}

/// Reads through /usr/bin/security, which is already in the ACL of the items Claude Code
/// creates (avoids a Keychain password prompt on every ad-hoc build of the app).
public struct KeychainCLICredentialReader: CredentialReading {
    public init() {}

    public func readCredential(service: String) async throws -> OAuthCredential {
        try await Task.detached(priority: .utility) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
            process.arguments = ["find-generic-password", "-s", service, "-w"]
            let out = Pipe()
            process.standardOutput = out
            process.standardError = Pipe()
            try process.run()
            let data = out.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            switch process.terminationStatus {
            case 0: return try CredentialParser.parse(data)
            case 44: throw CredentialError.notFound
            default: throw CredentialError.readFailed(process.terminationStatus)
            }
        }.value
    }
}
