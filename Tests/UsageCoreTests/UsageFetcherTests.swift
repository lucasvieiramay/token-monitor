import Testing
import Foundation
@testable import UsageCore

struct StubReader: CredentialReading {
    let result: Result<OAuthCredential, CredentialError>
    func readCredential(service: String) async throws -> OAuthCredential { try result.get() }
}

struct StubClient: UsageFetching {
    let result: Result<UsageSnapshot, UsageFetchError>
    func fetchUsage(accessToken: String) async throws -> UsageSnapshot { try result.get() }
}

@Suite struct UsageFetcherTests {
    let now = Date(timeIntervalSince1970: 10_000)
    let account = Account(name: "W", configDir: "/Users/test/.claude-work", home: "/Users/test")
    var snapshot: UsageSnapshot { UsageSnapshot(fiveHour: UsageWindow(utilization: 10, resetsAt: nil), sevenDay: nil, perModel: [], fetchedAt: now) }
    let valid = OAuthCredential(accessToken: "t", expiresAt: Date(timeIntervalSince1970: 20_000))

    func run(_ reader: Result<OAuthCredential, CredentialError>, _ client: Result<UsageSnapshot, UsageFetchError>) async -> Result<UsageSnapshot, AccountFailure> {
        await UsageFetcher(reader: StubReader(result: reader), client: StubClient(result: client)).fetch(account: account, now: now)
    }

    @Test func success() async { #expect(await run(.success(valid), .success(snapshot)) == .success(snapshot)) }
    @Test func notFound() async { #expect(await run(.failure(.notFound), .success(snapshot)) == .failure(.credentialNotFound)) }
    @Test func loggedOut() async { #expect(await run(.failure(.loggedOut), .success(snapshot)) == .failure(.loggedOut)) }
    @Test func expiredLocally() async {
        let old = OAuthCredential(accessToken: "t", expiresAt: Date(timeIntervalSince1970: 5_000))
        #expect(await run(.success(old), .success(snapshot)) == .failure(.tokenExpired))
    }
    @Test func unauthorized() async { #expect(await run(.success(valid), .failure(.unauthorized)) == .failure(.tokenExpired)) }
    @Test func rateLimited() async {
        #expect(await run(.success(valid), .failure(.rateLimited(retryAfter: 120))) == .failure(.rateLimited(until: now.addingTimeInterval(120))))
        #expect(await run(.success(valid), .failure(.rateLimited(retryAfter: nil))) == .failure(.rateLimited(until: now.addingTimeInterval(300))))
    }
    @Test func offline() async { #expect(await run(.success(valid), .failure(.network("x"))) == .failure(.offline)) }

    @Test func statusKeepsLastSnapshotOnFailure() {
        let s = AccountStatus().applying(.success(snapshot)).applying(.failure(.offline))
        #expect(s.snapshot == snapshot)
        #expect(s.failure == .offline)
        #expect(s.applying(.success(snapshot)).failure == nil)
    }
}
