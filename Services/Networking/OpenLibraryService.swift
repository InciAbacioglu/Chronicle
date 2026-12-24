import Foundation

/// Book search without an API key. Results use the same type as Google Books,
/// so the screens don't need to know where a book came from.
final class OpenLibraryService: Sendable {

    static let shared = OpenLibraryService()
    private init() {}

    struct Response: Decodable {
        let docs: [Doc]
        struct Doc: Decodable {
            let key: String
            let title: String
            let authorName: [String]?
            let coverI: Int?
            let numberOfPagesMedian: Int?
            let firstPublishYear: Int?
        }
    }

    func search(query: String, offset: Int = 0) async throws -> [GoogleBookItem] {
        guard !query.isBlank, let url = URL(string: APIConfiguration.openLibraryBase + "/search.json") else { return [] }
        let digits = query.filter { $0 != "-" && $0 != " " }
        let isbn = digits.range(of: #"^(\d{13}|\d{9}[\dXx])$"#, options: .regularExpression) != nil ? digits : nil

        let response: Response = try await APIClient.shared.get(url: url, queryItems: [
            URLQueryItem(name: "q", value: isbn.map { "isbn:\($0)" } ?? query),
            URLQueryItem(name: "limit", value: "20"),
            URLQueryItem(name: "offset", value: String(offset)),
            URLQueryItem(name: "fields", value: "key,title,author_name,cover_i,number_of_pages_median,first_publish_year"),
        ])
        return response.docs.map { Self.item(from: $0, isbn: isbn) }
    }

    static func item(from doc: Response.Doc, isbn: String?) -> GoogleBookItem {
        let cover = doc.coverI.map { "https://covers.openlibrary.org/b/id/\($0)-M.jpg" }
        return GoogleBookItem(id: doc.key, volumeInfo: .init(
            title: doc.title,
            authors: doc.authorName,
            publisher: nil,
            publishedDate: doc.firstPublishYear.map(String.init),
            description: nil,
            industryIdentifiers: isbn.map { [.init(type: $0.count == 13 ? "ISBN_13" : "ISBN_10", identifier: $0)] },
            pageCount: doc.numberOfPagesMedian,
            categories: nil,
            averageRating: nil,
            imageLinks: cover.map { .init(thumbnail: $0, smallThumbnail: nil) },
            language: nil))
    }
}
