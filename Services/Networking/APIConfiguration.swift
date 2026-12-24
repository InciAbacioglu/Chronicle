import Foundation

/// Base URLs and optional API keys.
/// Every search works without a key. A key adds Google Books results and TMDB posters, cast and trends.
/// Set one as an environment variable in the Xcode scheme, or as a build setting; never in the source.
enum APIConfiguration {

    // MARK: - Google Books
    /// Get a free key at: https://console.cloud.google.com → Books API
    static let googleBooksAPIKey: String? = key("GOOGLE_BOOKS_KEY")
    static let googleBooksBase = "https://www.googleapis.com/books/v1"

    // MARK: - TMDB
    /// Get a free key at: https://developer.themoviedb.org
    static let tmdbAPIKey: String? = key("TMDB_API_KEY")
    static let tmdbBase          = "https://api.themoviedb.org/3"
    static let tmdbImageBase     = "https://image.tmdb.org/t/p"
    static let tmdbPosterSize    = "w342"
    static let tmdbBackdropSize  = "w1280"

    // MARK: - AniList (no key needed for public queries)
    static let aniListBase = "https://graphql.anilist.co"

    // MARK: - OpenLibrary (no key)
    static let openLibraryBase = "https://openlibrary.org"

    // MARK: - TVmaze and Wikipedia (no key)
    static let tvMazeBase    = "https://api.tvmaze.com"
    static let wikipediaBase = "https://en.wikipedia.org/w/api.php"

    private static func key(_ name: String) -> String? {
        let value = ProcessInfo.processInfo.environment[name]
            ?? Bundle.main.object(forInfoDictionaryKey: name) as? String
        return value?.isBlank == false ? value : nil
    }

    static func tmdbPosterURL(_ path: String?) -> URL? {
        guard let path else { return nil }
        return URL(string: "\(tmdbImageBase)/\(tmdbPosterSize)\(path)")
    }

    static func tmdbBackdropURL(_ path: String?) -> URL? {
        guard let path else { return nil }
        return URL(string: "\(tmdbImageBase)/\(tmdbBackdropSize)\(path)")
    }
}
