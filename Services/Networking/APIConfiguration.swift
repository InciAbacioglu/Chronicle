import Foundation

/// API keys and base URLs.
/// Copy this to APIKeys.swift (gitignored), replace with real values.
enum APIConfiguration {

    // MARK: - Google Books
    /// Get a free key at: https://console.cloud.google.com → Books API
    static let googleBooksAPIKey: String = {
        ProcessInfo.processInfo.environment["GOOGLE_BOOKS_KEY"] ?? "YOUR_GOOGLE_BOOKS_API_KEY"
    }()
    static let googleBooksBase = "https://www.googleapis.com/books/v1"

    // MARK: - TMDB
    /// Get a free key at: https://developer.themoviedb.org
    static let tmdbAPIKey: String = {
        ProcessInfo.processInfo.environment["TMDB_API_KEY"] ?? "YOUR_TMDB_API_KEY"
    }()
    static let tmdbBase          = "https://api.themoviedb.org/3"
    static let tmdbImageBase     = "https://image.tmdb.org/t/p"
    static let tmdbPosterSize    = "w342"
    static let tmdbBackdropSize  = "w1280"

    // MARK: - AniList (no key needed for public queries)
    static let aniListBase = "https://graphql.anilist.co"

    // MARK: - OpenLibrary (no key)
    static let openLibraryBase = "https://openlibrary.org"

    static func tmdbPosterURL(_ path: String?) -> URL? {
        guard let path else { return nil }
        return URL(string: "\(tmdbImageBase)/\(tmdbPosterSize)\(path)")
    }

    static func tmdbBackdropURL(_ path: String?) -> URL? {
        guard let path else { return nil }
        return URL(string: "\(tmdbImageBase)/\(tmdbBackdropSize)\(path)")
    }
}
