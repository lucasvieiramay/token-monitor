import Foundation

public enum UsageFetchError: Error, Equatable {
    case unauthorized
    case rateLimited(retryAfter: TimeInterval?)
    case http(Int)
    case network(String)
    case invalidResponse
}

public protocol UsageFetching: Sendable {
    func fetchUsage(accessToken: String) async throws -> UsageSnapshot
}

public struct AnthropicUsageClient: UsageFetching {
    public static let endpoint = URL(string: "https://api.anthropic.com/api/oauth/usage")!
    let session: URLSession

    public init(session: URLSession = .shared) { self.session = session }

    public func fetchUsage(accessToken: String) async throws -> UsageSnapshot {
        var request = URLRequest(url: Self.endpoint, timeoutInterval: 20)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do { (data, response) = try await session.data(for: request) }
        catch { throw UsageFetchError.network(error.localizedDescription) }

        guard let http = response as? HTTPURLResponse else { throw UsageFetchError.invalidResponse }
        switch http.statusCode {
        case 200:
            do { return try UsageParser.parse(data) } catch { throw UsageFetchError.invalidResponse }
        case 401, 403:
            throw UsageFetchError.unauthorized
        case 429:
            let retry = http.value(forHTTPHeaderField: "Retry-After").flatMap { TimeInterval($0) }
            throw UsageFetchError.rateLimited(retryAfter: retry)
        default:
            throw UsageFetchError.http(http.statusCode)
        }
    }
}
