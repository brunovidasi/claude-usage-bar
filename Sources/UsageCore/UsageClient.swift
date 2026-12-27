import Foundation

/// Why a reading failed, in words for the menu.
public enum UsageError: Error, Equatable {
    case noLogin, expired, tooMany(retryAfter: TimeInterval?), refused(Int), unreadable, offline

    public var message: String {
        switch self {
        case .noLogin: "No Claude Code login found. Sign in to Claude Code first."
        case .expired: "The login has expired. Use Claude Code once to renew it."
        case .tooMany: "Anthropic asked to wait before the next reading."
        case .refused(let status): "Anthropic answered with an error (\(status))."
        case .unreadable: "Anthropic's answer has changed and can't be read."
        case .offline: "Can't reach Anthropic. Check the connection."
        }
    }
}

/// Asks Anthropic for the plan's usage. The login goes to api.anthropic.com and nowhere else:
/// a redirect is refused, and nothing is cached on disk.
public final class UsageClient: NSObject, URLSessionTaskDelegate, Sendable {
    private static let address = URL(string: "https://api.anthropic.com/api/oauth/usage")!

    /// The answer as it came, checked to be readable.
    public func read() async throws -> Data {
        let login = await Task.detached { Login.fromKeychain() }.value
        guard let login else { throw UsageError.noLogin }
        guard !login.isExpired(by: Date()) else { throw UsageError.expired }

        var request = URLRequest(url: Self.address, timeoutInterval: 20)
        request.setValue("Bearer \(login.token)", forHTTPHeaderField: "Authorization")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.setValue("claude-usage-bar", forHTTPHeaderField: "User-Agent")

        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        guard let (data, response) = try? await session.data(for: request, delegate: self),
              let http = response as? HTTPURLResponse else { throw UsageError.offline }

        switch http.statusCode {
        case 200: break
        case 401: throw UsageError.expired
        case 429: throw UsageError.tooMany(retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap(TimeInterval.init))
        default: throw UsageError.refused(http.statusCode)
        }
        guard Usage(json: data) != nil else { throw UsageError.unreadable }
        return data
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                           newRequest request: URLRequest) async -> URLRequest? { nil }
}
