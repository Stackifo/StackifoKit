import Foundation

/// Errors surfaced by ``StackifoClient``.
public enum StackifoError: Error, LocalizedError, Equatable {

    /// No API key was set on the client, but the endpoint requires one.
    case missingAPIKey

    /// The request URL could not be built.
    case invalidURL

    /// The transport layer failed (no connectivity, timeout, cancelled, …).
    case transport(String)

    /// The response was not a valid HTTP response.
    case invalidResponse

    /// The server returned a non-2xx status. `message` is the API's
    /// `{"error": "..."}` body when present.
    case api(status: Int, message: String?)

    /// The response body could not be decoded into the expected type.
    case decoding(String)

    // Convenience classifiers for common statuses ---------------------------

    /// `true` for a 401 response.
    public var isUnauthorized: Bool {
        if case let .api(status, _) = self { return status == 401 }
        return false
    }

    /// `true` for a 404 response.
    public var isNotFound: Bool {
        if case let .api(status, _) = self { return status == 404 }
        return false
    }

    /// `true` for a 409 response (slug/name conflict).
    public var isConflict: Bool {
        if case let .api(status, _) = self { return status == 409 }
        return false
    }

    /// `true` for a 429 response (rate-limited or monthly quota reached).
    public var isRateLimited: Bool {
        if case let .api(status, _) = self { return status == 429 }
        return false
    }

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "No API key set. Initialise StackifoClient(apiKey:) with your key."
        case .invalidURL:
            return "Could not build a valid request URL."
        case .transport(let m):
            return "Network error: \(m)"
        case .invalidResponse:
            return "The server returned an invalid response."
        case .api(let status, let message):
            return message.map { "API error \(status): \($0)" } ?? "API error \(status)."
        case .decoding(let m):
            return "Failed to decode response: \(m)"
        }
    }
}
