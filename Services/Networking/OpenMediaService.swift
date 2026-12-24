import Foundation

/// Film and series search without an API key: TVmaze for series, Wikipedia for films.
final class OpenMediaService: Sendable {

    static let shared = OpenMediaService()
    private init() {}

    // MARK: - Series
    struct ShowHit: Decodable {
        let show: Show
        struct Show: Decodable {
            let id: Int
            let name: String
            let genres: [String]?
            let averageRuntime: Int?
            let premiered: String?
            let summary: String?
            let image: Image?
            struct Image: Decodable { let medium: String? }
        }
    }

    func searchShows(query: String) async throws -> [TMDBTVShow] {
        guard let url = URL(string: APIConfiguration.tvMazeBase + "/search/shows") else { return [] }
        let hits: [ShowHit] = try await APIClient.shared.get(
            url: url, queryItems: [URLQueryItem(name: "q", value: query)])
        return hits.map(\.show).map(Self.show(from:))
    }

    static func show(from show: ShowHit.Show) -> TMDBTVShow {
        TMDBTVShow(
            id: show.id, name: show.name, originalName: nil,
            overview: show.summary?.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression),
            posterPath: nil, firstAirDate: show.premiered, voteAverage: nil,
            numberOfEpisodes: nil, numberOfSeasons: nil,
            fromTMDB: false,
            posterAddress: show.image?.medium?.replacingOccurrences(of: "http://", with: "https://"),
            runtime: show.averageRuntime, genres: show.genres)
    }

    // MARK: - Films
    struct WikiResponse: Decodable {
        let query: Query?
        struct Query: Decodable { let pages: [Page] }
        struct Page: Decodable {
            let pageid: Int
            let title: String
            let index: Int?
            let description: String?
            let extract: String?
        }
    }

    func searchMovies(query: String) async throws -> [TMDBMovie] {
        guard let url = URL(string: APIConfiguration.wikipediaBase) else { return [] }
        let response: WikiResponse = try await APIClient.shared.get(url: url, queryItems: [
            URLQueryItem(name: "action", value: "query"),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "formatversion", value: "2"),
            URLQueryItem(name: "generator", value: "search"),
            URLQueryItem(name: "gsrsearch", value: query + " film"),
            URLQueryItem(name: "gsrlimit", value: "20"),
            URLQueryItem(name: "prop", value: "description|extracts"),
            URLQueryItem(name: "exintro", value: "1"),
            URLQueryItem(name: "explaintext", value: "1"),
            URLQueryItem(name: "exchars", value: "400"),
            URLQueryItem(name: "exlimit", value: "20"),
        ])
        return Self.movies(from: response.query?.pages ?? [])
    }

    /// Keeps pages whose short description reads like "2010 film by Christopher Nolan".
    static func movies(from pages: [WikiResponse.Page]) -> [TMDBMovie] {
        pages.sorted { ($0.index ?? .max) < ($1.index ?? .max) }.compactMap { page in
            guard let about = page.description,
                  about.range(of: #"^(19|20)\d\d\b.*\bfilm\b"#, options: [.regularExpression, .caseInsensitive]) != nil,
                  about.range(of: #"\b(soundtrack|score|album|series|franchise)\b"#,
                              options: [.regularExpression, .caseInsensitive]) == nil
            else { return nil }
            return TMDBMovie(
                id: page.pageid,
                title: page.title.replacingOccurrences(of: #" \([^)]*film\)$"#, with: "", options: .regularExpression),
                originalTitle: nil, overview: page.extract, posterPath: nil, backdropPath: nil,
                releaseDate: String(about.prefix(4)), voteAverage: nil, genreIds: nil, runtime: nil,
                fromTMDB: false)
        }
    }
}
