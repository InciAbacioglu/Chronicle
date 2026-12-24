import Foundation

// MARK: - TMDB DTOs

struct TMDBMovieResponse: Decodable {
    let results: [TMDBMovie]
    let totalResults: Int
    let totalPages: Int
}

struct TMDBMovie: Decodable, Identifiable {
    let id: Int
    let title: String
    let originalTitle: String?
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let voteAverage: Double?
    let genreIds: [Int]?
    let runtime: Int?
    /// `false` when the result came from a keyless source.
    var fromTMDB: Bool? = nil

    var posterURL: URL? { APIConfiguration.tmdbPosterURL(posterPath) }

    func toMediaItem() -> MediaItem {
        let item       = MediaItem(
            title:     title,
            type:      .movie,
            posterURL: posterURL?.absoluteString,
            overview:  overview
        )
        if fromTMDB != false { item.tmdbID = id }
        item.releaseDate = releaseDate
        item.runtime     = runtime
        return item
    }
}

struct TMDBTVResponse: Decodable {
    let results: [TMDBTVShow]
    let totalResults: Int
}

struct TMDBTVShow: Decodable, Identifiable {
    let id: Int
    let name: String
    let originalName: String?
    let overview: String?
    let posterPath: String?
    let firstAirDate: String?
    let voteAverage: Double?
    let numberOfEpisodes: Int?
    let numberOfSeasons: Int?
    /// `false` when the result came from a keyless source.
    var fromTMDB: Bool? = nil
    var posterAddress: String? = nil
    var runtime: Int? = nil
    var genres: [String]? = nil

    var posterURL: URL? {
        posterAddress.flatMap(URL.init(string:)) ?? APIConfiguration.tmdbPosterURL(posterPath)
    }

    func toMediaItem() -> MediaItem {
        let item          = MediaItem(
            title:        name,
            type:         .tvShow,
            posterURL:    posterURL?.absoluteString,
            overview:     overview
        )
        if fromTMDB != false { item.tmdbID = id }
        item.runtime      = runtime
        item.genres       = genres ?? []
        item.releaseDate  = firstAirDate
        item.totalEpisodes = numberOfEpisodes
        item.totalSeasons  = numberOfSeasons
        return item
    }
}

struct TMDBMovieDetail: Decodable {
    let id: Int
    let title: String
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let runtime: Int?
    let voteAverage: Double?
    let genres: [TMDBGenre]?
    let credits: TMDBCredits?

    struct TMDBGenre: Decodable { let id: Int; let name: String }
    struct TMDBCredits: Decodable {
        let cast: [TMDBCastMember]?
        let crew: [TMDBCrewMember]?
    }
    struct TMDBCastMember: Decodable { let name: String; let character: String?; let profilePath: String? }
    struct TMDBCrewMember: Decodable { let name: String; let job: String? }

    var director: String? { credits?.crew?.first(where: { $0.job == "Director" })?.name }
}

// MARK: - TMDB Service
final class TMDBService {

    static let shared = TMDBService()
    private let client = APIClient.shared
    private init() {}

    var isConfigured: Bool { APIConfiguration.tmdbAPIKey != nil }

    private var base: URL { URL(string: APIConfiguration.tmdbBase)! }
    private var commonParams: [URLQueryItem] {
        [URLQueryItem(name: "api_key", value: APIConfiguration.tmdbAPIKey)]
    }

    // MARK: - Search
    func searchMovies(query: String, page: Int = 1) async throws -> [TMDBMovie] {
        guard !query.isBlank else { return [] }
        let response: TMDBMovieResponse = try await client.get(
            url: base.appendingPathComponent("search/movie"),
            queryItems: commonParams + [
                URLQueryItem(name: "query", value: query),
                URLQueryItem(name: "page",  value: String(page)),
            ]
        )
        return response.results
    }

    func searchTV(query: String, page: Int = 1) async throws -> [TMDBTVShow] {
        guard !query.isBlank else { return [] }
        let response: TMDBTVResponse = try await client.get(
            url: base.appendingPathComponent("search/tv"),
            queryItems: commonParams + [
                URLQueryItem(name: "query", value: query),
                URLQueryItem(name: "page",  value: String(page)),
            ]
        )
        return response.results
    }

    // MARK: - Detail
    func movieDetail(id: Int) async throws -> TMDBMovieDetail {
        try await client.get(
            url: base.appendingPathComponent("movie/\(id)"),
            queryItems: commonParams + [URLQueryItem(name: "append_to_response", value: "credits")]
        )
    }

    // MARK: - Trending
    func trendingMovies() async throws -> [TMDBMovie] {
        let response: TMDBMovieResponse = try await client.get(
            url: base.appendingPathComponent("trending/movie/week"),
            queryItems: commonParams
        )
        return response.results
    }

    func trendingTV() async throws -> [TMDBTVShow] {
        let response: TMDBTVResponse = try await client.get(
            url: base.appendingPathComponent("trending/tv/week"),
            queryItems: commonParams
        )
        return response.results
    }

    // MARK: - TMDB genre map
    static let genreMap: [Int: String] = [
        28: "Action", 12: "Adventure", 16: "Animation", 35: "Comedy", 80: "Crime",
        99: "Documentary", 18: "Drama", 10751: "Family", 14: "Fantasy", 36: "History",
        27: "Horror", 10402: "Music", 9648: "Mystery", 10749: "Romance",
        878: "Sci-Fi", 10770: "TV Movie", 53: "Thriller", 10752: "War", 37: "Western",
    ]
}
