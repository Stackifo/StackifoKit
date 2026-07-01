import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// A lightweight async client for the Stackifo v1 REST API.
///
/// ```swift
/// let client = StackifoClient(apiKey: "YOUR_API_KEY")
/// try await client.log(project: "website", channel: "signups",
///                       event: "New signup", tags: ["plan": "pro"])
/// ```
public final class StackifoClient {

    /// Production base URL for the Stackifo API.
    public static let productionBaseURL = URL(string: "https://api.stackifo.com")!

    /// The Bearer API key sent on authorized requests.
    public var apiKey: String?

    /// Base URL (no trailing slash). Defaults to production.
    public let baseURL: URL

    private let session: URLSession
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    /// Create a client with your API key.
    public init(apiKey: String? = nil,
                baseURL: URL = StackifoClient.productionBaseURL,
                session: URLSession = .shared) {
        self.apiKey = apiKey
        // Normalise away any trailing slash so path concatenation is predictable.
        var s = baseURL.absoluteString
        while s.hasSuffix("/") { s.removeLast() }
        self.baseURL = URL(string: s) ?? baseURL
        self.session = session
    }

    // MARK: - Request engine

    private func makeURL(_ path: String, _ query: [URLQueryItem]) throws -> URL {
        guard var comps = URLComponents(string: baseURL.absoluteString + path) else {
            throw StackifoError.invalidURL
        }
        if !query.isEmpty { comps.queryItems = query }
        guard let url = comps.url else { throw StackifoError.invalidURL }
        return url
    }

    private func perform(_ request: URLRequest) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw StackifoError.transport(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw StackifoError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? decoder.decode(APIErrorBody.self, from: data))?.error
            throw StackifoError.api(status: http.statusCode, message: message)
        }
        return data
    }

    private func decode<R: Decodable>(_ type: R.Type, from data: Data) throws -> R {
        do { return try decoder.decode(R.self, from: data) }
        catch { throw StackifoError.decoding(String(describing: error)) }
    }

    private func requestData(method: String,
                             path: String,
                             query: [URLQueryItem],
                             bodyData: Data?,
                             authorized: Bool) async throws -> Data {
        let url = try makeURL(path, query)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if authorized {
            guard let key = apiKey, !key.isEmpty else { throw StackifoError.missingAPIKey }
            req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
        if let bodyData {
            req.httpBody = bodyData
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return try await perform(req)
    }

    /// Perform a request without a body.
    func request<R: Decodable>(_ method: String,
                               _ path: String,
                               query: [URLQueryItem] = [],
                               authorized: Bool = true) async throws -> R {
        let data = try await requestData(method: method, path: path, query: query,
                                         bodyData: nil, authorized: authorized)
        return try decode(R.self, from: data)
    }

    /// Perform a request with a JSON-encoded body.
    @discardableResult
    func send<R: Decodable, B: Encodable>(_ method: String,
                                          _ path: String,
                                          body: B,
                                          query: [URLQueryItem] = [],
                                          authorized: Bool = true) async throws -> R {
        let encoded: Data
        do { encoded = try encoder.encode(body) }
        catch { throw StackifoError.decoding("Failed to encode request body: \(error)") }
        let data = try await requestData(method: method, path: path, query: query,
                                         bodyData: encoded, authorized: authorized)
        return try decode(R.self, from: data)
    }

    func offsetQuery(_ offset: Int) -> [URLQueryItem] {
        [URLQueryItem(name: "offset", value: String(max(0, offset)))]
    }
}
