import Foundation

// MARK: - Google Books DTOs
struct GoogleBooksResponse: Decodable {
    let totalItems: Int
    let items: [GoogleBookItem]?
}

struct GoogleBookItem: Decodable, Identifiable {
    let id: String
    let volumeInfo: VolumeInfo

    struct VolumeInfo: Decodable {
        let title: String
        let authors: [String]?
        let publisher: String?
        let publishedDate: String?
        let description: String?
        let industryIdentifiers: [Identifier]?
        let pageCount: Int?
        let categories: [String]?
        let averageRating: Double?
        let imageLinks: ImageLinks?
        let language: String?

        struct Identifier: Decodable {
            let type: String
            let identifier: String
        }

        struct ImageLinks: Decodable {
            let thumbnail: String?
            let smallThumbnail: String?

            var httpsThumbail: String? {
                thumbnail?.replacingOccurrences(of: "http://", with: "https://")
            }
        }

        var isbn: String? {
            industryIdentifiers?.first(where: { $0.type == "ISBN_13" })?.identifier
            ?? industryIdentifiers?.first(where: { $0.type == "ISBN_10" })?.identifier
        }
    }

    /// Convert to our local Book model
    func toBook() -> Book {
        let book           = Book(
            title:     volumeInfo.title,
            authors:   volumeInfo.authors ?? [],
            coverURL:  volumeInfo.imageLinks?.httpsThumbail,
            pageCount: volumeInfo.pageCount,
            desc:      volumeInfo.description
        )
        book.googleBooksID = id
        book.isbn          = volumeInfo.isbn
        book.genres        = volumeInfo.categories ?? []
        book.publishedDate = volumeInfo.publishedDate
        return book
    }
}

// MARK: - Google Books Service
final class GoogleBooksService {

    static let shared = GoogleBooksService()
    private let client = APIClient.shared
    private init() {}

    private var baseURL: URL { URL(string: APIConfiguration.googleBooksBase)! }

    // MARK: - Search
    func search(query: String, maxResults: Int = 20, startIndex: Int = 0) async throws -> [GoogleBookItem] {
        guard !query.isBlank else { return [] }

        let response: GoogleBooksResponse = try await client.get(
            url: baseURL.appendingPathComponent("volumes"),
            queryItems: [
                URLQueryItem(name: "q",          value: query),
                URLQueryItem(name: "maxResults",  value: String(maxResults)),
                URLQueryItem(name: "startIndex",  value: String(startIndex)),
                URLQueryItem(name: "langRestrict",value: "en"),
                URLQueryItem(name: "printType",   value: "books"),
                URLQueryItem(name: "key",         value: APIConfiguration.googleBooksAPIKey),
            ]
        )
        return response.items ?? []
    }

    // MARK: - Fetch by ISBN
    func fetchByISBN(_ isbn: String) async throws -> GoogleBookItem? {
        let response: GoogleBooksResponse = try await client.get(
            url: baseURL.appendingPathComponent("volumes"),
            queryItems: [
                URLQueryItem(name: "q",   value: "isbn:\(isbn)"),
                URLQueryItem(name: "key", value: APIConfiguration.googleBooksAPIKey),
            ]
        )
        return response.items?.first
    }

    // MARK: - Fetch by ID
    func fetchByID(_ googleID: String) async throws -> GoogleBookItem {
        try await client.get(
            url: baseURL.appendingPathComponent("volumes").appendingPathComponent(googleID),
            queryItems: [URLQueryItem(name: "key", value: APIConfiguration.googleBooksAPIKey)]
        )
    }
}
