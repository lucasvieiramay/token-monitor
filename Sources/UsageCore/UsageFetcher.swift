import Foundation

public enum AccountFailure: Error, Equatable, Sendable {
    case credentialNotFound
    case loggedOut
    case tokenExpired
    case rateLimited(until: Date)
    case offline
    case other(String)

    public var message: String {
        switch self {
        case .credentialNotFound: return "Credential not found. Log in to Claude Code using this folder."
        case .loggedOut: return "Logged out. Run /login in Claude Code using this folder."
        case .tokenExpired: return "Token expired. Open Claude Code on this account to refresh it."
        case .rateLimited(let until): return "Rate limited. Retrying \(AgeFormatter.untilDescription(until))."
        case .offline: return "No connection."
        case .other(let text): return text
        }
    }
}

public struct AccountStatus: Equatable, Sendable {
    public var snapshot: UsageSnapshot?
    public var failure: AccountFailure?
    public init(snapshot: UsageSnapshot? = nil, failure: AccountFailure? = nil) {
        self.snapshot = snapshot; self.failure = failure
    }
    public func applying(_ result: Result<UsageSnapshot, AccountFailure>) -> AccountStatus {
        switch result {
        case .success(let s): return AccountStatus(snapshot: s, failure: nil)
        case .failure(let f): return AccountStatus(snapshot: snapshot, failure: f)
        }
    }
}

public struct UsageFetcher: Sendable {
    public static let defaultBackoff: TimeInterval = 300
    public static let live = UsageFetcher(reader: KeychainCLICredentialReader(), client: AnthropicUsageClient())

    let reader: any CredentialReading
    let client: any UsageFetching

    public init(reader: any CredentialReading, client: any UsageFetching) {
        self.reader = reader; self.client = client
    }

    public func fetch(account: Account, now: Date) async -> Result<UsageSnapshot, AccountFailure> {
        let credential: OAuthCredential
        do { credential = try await reader.readCredential(service: account.keychainService) }
        catch CredentialError.notFound { return .failure(.credentialNotFound) }
        catch CredentialError.loggedOut { return .failure(.loggedOut) }
        catch { return .failure(.other("Could not read the credential from the Keychain.")) }

        if credential.isExpired(now: now) { return .failure(.tokenExpired) }

        do { return .success(try await client.fetchUsage(accessToken: credential.accessToken)) }
        catch let error as UsageFetchError {
            switch error {
            case .unauthorized: return .failure(.tokenExpired)
            case .rateLimited(let retry): return .failure(.rateLimited(until: now.addingTimeInterval(retry ?? Self.defaultBackoff)))
            case .network: return .failure(.offline)
            case .http(let code): return .failure(.other("API error (HTTP \(code))."))
            case .invalidResponse: return .failure(.other("Unexpected API response."))
            }
        } catch { return .failure(.other(error.localizedDescription)) }
    }
}
