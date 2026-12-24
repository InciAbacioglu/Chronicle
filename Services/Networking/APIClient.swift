import Foundation

// MARK: - Errors
enum APIError: LocalizedError {
    case invalidURL
    case badResponse(statusCode: Int)
    case decodingFailed(Error)
    case noData
    case networkUnavailable
    case rateLimited
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:             return "Invalid URL."
        case .badResponse(let code):  return "Server returned \(code)."
        case .decodingFailed(let e):  return "Parsing error: \(e.localizedDescription)"
        case .noData:                 return "No data received."
        case .networkUnavailable:     return "No internet connection."
        case .rateLimited:            return "Too many requests. Please slow down."
        case .unknown(let e):         return e.localizedDescription
        }
    }
}

// MARK: - Generic API Client
final class APIClient {

    static let shared = APIClient()

    private let session: URLSession
    private let decoder: JSONDecoder

    private init() {
        let config                        = URLSessionConfiguration.default
        config.timeoutIntervalForRequest  = 15
        config.timeoutIntervalForResource = 30
        config.requestCachePolicy         = .returnCacheDataElseLoad
        config.urlCache                   = URLCache(
            memoryCapacity: 20 * 1024 * 1024,    // 20 MB
            diskCapacity:   100 * 1024 * 1024,   // 100 MB
            diskPath:       "chronicle_api_cache"
        )
        self.session = URLSession(configuration: config)
        self.decoder = JSONDecoder()
        self.decoder.keyDecodingStrategy = .convertFromSnakeCase
    }

    // MARK: - Generic GET
    func get<T: Decodable>(
        url: URL,
        headers: [String: String] = [:],
        queryItems: [URLQueryItem] = [],
        cachePolicy: URLRequest.CachePolicy = .returnCacheDataElseLoad
    ) async throws -> T {
        guard var components   = URLComponents(url: url, resolvingAgainstBaseURL: false) else { throw APIError.invalidURL }
        if !queryItems.isEmpty {
            components.queryItems = (components.queryItems ?? []) + queryItems
        }

        guard let finalURL = components.url else { throw APIError.invalidURL }

        var request            = URLRequest(url: finalURL, cachePolicy: cachePolicy)
        request.httpMethod     = "GET"
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }

        return try await execute(request)
    }

    // MARK: - Generic POST (for GraphQL etc.)
    func post<Body: Encodable, Response: Decodable>(
        url: URL,
        body: Body,
        headers: [String: String] = [:]
    ) async throws -> Response {
        var request            = URLRequest(url: url)
        request.httpMethod     = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        request.httpBody       = try JSONEncoder().encode(body)
        return try await execute(request)
    }

    // MARK: - Execution with retry
    private func execute<T: Decodable>(_ request: URLRequest, retries: Int = 2) async throws -> T {
        do {
            let (data, response) = try await session.data(for: request)

            guard let http = response as? HTTPURLResponse else { throw APIError.noData }

            switch http.statusCode {
            case 200...299: break
            case 429:        throw APIError.rateLimited
            default:         throw APIError.badResponse(statusCode: http.statusCode)
            }

            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                throw APIError.decodingFailed(error)
            }

        } catch let error as APIError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            if retries > 0 {
                try await Task.sleep(for: .milliseconds(500))
                return try await execute(request, retries: retries - 1)
            }
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain {
                throw APIError.networkUnavailable
            }
            throw APIError.unknown(error)
        }
    }
}
