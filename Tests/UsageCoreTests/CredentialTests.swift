import Testing
import Foundation
@testable import UsageCore

@Suite struct CredentialTests {
    @Test func parsesTokenAndExpiry() throws {
        let json = #"{"claudeAiOauth":{"accessToken":"tok","refreshToken":"r","expiresAt":1764583200000,"scopes":[]}}"#
        let c = try CredentialParser.parse(Data(json.utf8))
        #expect(c.accessToken == "tok")
        #expect(c.expiresAt == Date(timeIntervalSince1970: 1_764_583_200))
        #expect(c.isExpired(now: Date(timeIntervalSince1970: 1_764_583_201)))
        #expect(!c.isExpired(now: Date(timeIntervalSince1970: 1_764_583_199)))
    }
    @Test func missingExpiryIsNeverExpired() throws {
        let c = try CredentialParser.parse(Data(#"{"claudeAiOauth":{"accessToken":"tok"}}"#.utf8))
        #expect(c.expiresAt == nil)
        #expect(!c.isExpired(now: .distantFuture))
    }
    @Test func malformed() {
        #expect(throws: CredentialError.malformed) { try CredentialParser.parse(Data(#"{"other":1}"#.utf8)) }
        #expect(throws: CredentialError.malformed) { try CredentialParser.parse(Data("x".utf8)) }
    }
    @Test func emptyTokenIsLoggedOut() {
        let json = #"{"claudeAiOauth":{"accessToken":"","refreshToken":"","expiresAt":0,"scopes":[]}}"#
        #expect(throws: CredentialError.loggedOut) { try CredentialParser.parse(Data(json.utf8)) }
    }
}
