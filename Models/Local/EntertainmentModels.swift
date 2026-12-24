import Foundation
import SwiftData

@Model
final class MediaItem {
    @Attribute(.unique) var id: UUID
    var tmdbID: Int?
    var anilistID: Int?
    var type: String                      // MediaType.rawValue
    var title: String
    var originalTitle: String?
    @Attribute(.externalStorage) var posterData: Data?
    var posterURL: String?
    var genres: [String]
    var releaseDate: String?
    var overview: String?
    var status: String                    // WatchStatus.rawValue
    var rating: Double?
    var review: String?
    var isFavorite: Bool
    var startedAt: Date?
    var completedAt: Date?
    var totalEpisodes: Int?
    var totalSeasons: Int?
    var episodesWatched: Int
    var runtime: Int?                     // minutes (for movies)
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade) var watchSessions: [WatchSession]

    init(
        title: String,
        type: MediaType,
        posterURL: String? = nil,
        overview: String? = nil
    ) {
        self.id              = UUID()
        self.title           = title
        self.type            = type.rawValue
        self.posterURL       = posterURL
        self.overview        = overview
        self.genres          = []
        self.status          = WatchStatus.planToWatch.rawValue
        self.episodesWatched = 0
        self.isFavorite      = false
        self.createdAt       = .now
        self.updatedAt       = .now
        self.watchSessions   = []
    }

    var mediaType: MediaType {
        MediaType(rawValue: type) ?? .movie
    }

    var watchStatus: WatchStatus {
        get { WatchStatus(rawValue: status) ?? .planToWatch }
        set { status = newValue.rawValue; updatedAt = .now }
    }

    var progressFraction: Double {
        guard let total = totalEpisodes, total > 0 else { return 0 }
        return Double(episodesWatched) / Double(total)
    }

    var totalWatchTimeMinutes: Int {
        watchSessions.reduce(0) { $0 + ($1.durationMinutes ?? 0) }
    }

    var isSerial: Bool {
        mediaType == .tvShow || mediaType == .anime
    }
}

@Model
final class WatchSession {
    @Attribute(.unique) var id: UUID
    var mediaItemID: UUID
    var watchedAt: Date
    var durationMinutes: Int?
    var episodeNumber: Int?
    var seasonNumber: Int?
    var platform: String?
    var notes: String?

    init(
        mediaItemID: UUID,
        episodeNumber: Int? = nil,
        seasonNumber: Int? = nil,
        durationMinutes: Int? = nil
    ) {
        self.id              = UUID()
        self.mediaItemID     = mediaItemID
        self.watchedAt       = .now
        self.episodeNumber   = episodeNumber
        self.seasonNumber    = seasonNumber
        self.durationMinutes = durationMinutes
    }
}
