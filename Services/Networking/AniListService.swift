import Foundation

// MARK: - AniList GraphQL DTOs
struct AniListSearchResponse: Decodable {
    let data: AniListData

    struct AniListData: Decodable {
        let page: AniListPage
    }

    struct AniListPage: Decodable {
        let media: [AniListMedia]
    }
}

struct AniListMedia: Decodable, Identifiable {
    let id: Int
    let title: Title
    let coverImage: CoverImage?
    let description: String?
    let episodes: Int?
    let chapters: Int?
    let averageScore: Int?
    let genres: [String]?
    let startDate: FuzzyDate?
    let type: String?
    let format: String?

    struct Title: Decodable {
        let romaji: String?
        let english: String?
        var display: String { english ?? romaji ?? "Unknown" }
    }

    struct CoverImage: Decodable {
        let large: String?
        let medium: String?
    }

    struct FuzzyDate: Decodable {
        let year: Int?
        var yearString: String? { year.map(String.init) }
    }

    var mediaType: MediaType { type == "MANGA" ? .manga : .anime }

    func toMediaItem() -> MediaItem {
        let item          = MediaItem(
            title:        title.display,
            type:         mediaType,
            posterURL:    coverImage?.large,
            overview:     description?.replacingOccurrences(of: "<br>", with: "\n")
                                       .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        )
        item.anilistID     = id
        item.totalEpisodes = episodes ?? chapters
        item.genres        = genres ?? []
        item.releaseDate   = startDate?.yearString
        if let score = averageScore { item.rating = Double(score) / 20 }  // 0-100 → 0-5
        return item
    }
}

// MARK: - AniList Service
final class AniListService {

    static let shared = AniListService()
    private let client = APIClient.shared
    private init() {}

    private var base: URL { URL(string: APIConfiguration.aniListBase)! }

    struct GraphQLBody: Encodable {
        let query: String
        let variables: [String: String]
    }

    struct GraphQLResponse: Decodable {
        let data: ResponseData
        struct ResponseData: Decodable {
            let page: Page
            struct Page: Decodable {
                let media: [AniListMedia]
            }
        }
    }

    // MARK: - Search anime
    func searchAnime(query: String, page: Int = 1) async throws -> [AniListMedia] {
        try await search(query: query, type: "ANIME", page: page)
    }

    // MARK: - Search manga
    func searchManga(query: String, page: Int = 1) async throws -> [AniListMedia] {
        try await search(query: query, type: "MANGA", page: page)
    }

    private func search(query: String, type: String, page: Int) async throws -> [AniListMedia] {
        guard !query.isBlank else { return [] }

        let gql = """
        query ($search: String, $type: MediaType, $page: Int) {
          Page(page: $page, perPage: 20) {
            media(search: $search, type: $type, sort: POPULARITY_DESC) {
              id
              title { romaji english }
              coverImage { large medium }
              description(asHtml: false)
              episodes
              chapters
              averageScore
              genres
              startDate { year }
              type
              format
            }
          }
        }
        """

        let body = GraphQLBody(query: gql, variables: [
            "search": query,
            "type":   type,
            "page":   String(page),
        ])

        let response: GraphQLResponse = try await client.post(url: base, body: body)
        return response.data.page.media
    }
}
