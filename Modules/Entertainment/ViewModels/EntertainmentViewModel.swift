import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class EntertainmentViewModel {

    // MARK: - Library state
    var items: [MediaItem] = []
    var typeFilter: MediaType? = nil
    var statusFilter: WatchStatus? = nil

    // MARK: - Discover state
    var trendingMovies: [TMDBMovie]  = []
    var trendingShows:  [TMDBTVShow] = []
    var isLoadingTrending = false

    // MARK: - Computed
    var filtered: [MediaItem] {
        items.filter { item in
            (typeFilter == nil || item.mediaType == typeFilter) &&
            (statusFilter == nil || item.watchStatus == statusFilter)
        }
    }

    var watchingNow: [MediaItem]   { items.filter { $0.watchStatus == .watching } }
    var completedCount: Int        { items.filter { $0.watchStatus == .completed }.count }
    var totalWatchHours: Double    { Double(items.reduce(0) { $0 + $1.totalWatchTimeMinutes }) / 60 }

    var genreBreakdown: [(String, Int)] {
        var counts: [String: Int] = [:]
        items.flatMap(\.genres).forEach { counts[$0, default: 0] += 1 }
        return counts.sorted { $0.value > $1.value }.prefix(6).map { ($0.key, $0.value) }
    }

    // MARK: - Load
    func load(context: ModelContext) {
        do {
            items = try context.fetch(
                FetchDescriptor<MediaItem>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
            )
        } catch { print("Entertainment load error:", error) }
    }

    // MARK: - Discover
    func loadTrending() async {
        guard TMDBService.shared.isConfigured, trendingMovies.isEmpty, !isLoadingTrending else { return }
        isLoadingTrending = true
        async let movies = (try? TMDBService.shared.trendingMovies()) ?? []
        async let shows  = (try? TMDBService.shared.trendingTV()) ?? []
        trendingMovies = await movies
        trendingShows  = await shows
        isLoadingTrending = false
    }

    // MARK: - Save
    func save(_ item: MediaItem, context: ModelContext) throws {
        context.insert(item)
        let event = TimelineEvent(
            sourceModuleID: "entertainment",
            sourceEntityID: item.id,
            eventType: .mediaAdded,
            title: "Added “\(item.title)”"
        )
        context.insert(event)
        try context.save()
        load(context: context)
        ChronicleAnimations.notification(.success)

        // XP + quest tracking
        if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
            XPService.shared.award(.mediaAdded, to: profile, context: context)
        }
    }

    // MARK: - Update status
    func updateStatus(_ item: MediaItem, to status: WatchStatus, context: ModelContext) throws {
        guard item.watchStatus != status else { return }
        item.watchStatus = status
        if status == .watching && item.startedAt == nil { item.startedAt = .now }

        // Finishing the same title twice doesn't pay twice.
        let event: TimelineEventType = item.mediaType == .movie ? .movieWatched : .showCompleted
        let isFirst = status == .completed && !context.hasTimelineEvent(event, for: item.id)
        item.completedAt = status == .completed ? .now : nil
        if isFirst {
            context.insert(TimelineEvent(
                sourceModuleID: "entertainment", sourceEntityID: item.id,
                eventType: event,
                title: item.mediaType == .movie ? "Watched “\(item.title)”" : "Finished “\(item.title)”"))
            ChronicleAnimations.notification(.success)
        }
        try context.save()
        load(context: context)

        if isFirst, let profile = context.userProfile {
            XPService.shared.award(item.mediaType == .movie ? .movieWatched : .showCompleted, to: profile, context: context)
            XPService.shared.checkMediaAchievements(
                moviesWatched: items.filter { $0.mediaType == .movie && $0.watchStatus == .completed }.count,
                profile: profile, context: context)
        }
    }

    // MARK: - Log a watch
    func logWatch(for item: MediaItem, context: ModelContext) throws {
        item.watchSessions.append(WatchSession(mediaItemID: item.id, durationMinutes: item.runtime))
        item.updatedAt = .now
        try context.save()
        try updateStatus(item, to: .completed, context: context)
        load(context: context)
        DailyQuestService.shared.trackProgress(type: "log_media", context: context)
    }

    func logEpisode(for item: MediaItem, season: Int, episode: Int, context: ModelContext) throws {
        item.watchSessions.append(WatchSession(
            mediaItemID: item.id, episodeNumber: episode, seasonNumber: season, durationMinutes: item.runtime))
        item.updatedAt = .now
        if item.mediaType == .tvShow {
            // Episode numbers start again each season, so count the different ones.
            let seen = Set(item.watchSessions.map { "\($0.seasonNumber ?? 1)-\($0.episodeNumber ?? 0)" })
            item.episodesWatched = max(item.episodesWatched, seen.count)
        } else {
            item.episodesWatched = max(item.episodesWatched, episode)
        }
        context.insert(TimelineEvent(
            sourceModuleID: "entertainment", sourceEntityID: item.id, eventType: .episodeWatched,
            title: "Watched \(item.title) S\(season)E\(episode)"))
        try context.save()

        if let profile = context.userProfile {
            XPService.shared.award(.episodeLogged, to: profile, context: context)
        }
        DailyQuestService.shared.trackProgress(type: "log_media", context: context)

        if let total = item.totalEpisodes, total > 0, item.episodesWatched >= total {
            try updateStatus(item, to: .completed, context: context)
        } else if item.watchStatus == .planToWatch {
            try updateStatus(item, to: .watching, context: context)
        }
        load(context: context)
    }

    /// The season and episode that most likely come next.
    func nextEpisode(for item: MediaItem) -> (season: Int, episode: Int) {
        guard let last = item.watchSessions.filter({ $0.episodeNumber != nil })
            .max(by: { ($0.seasonNumber ?? 1, $0.episodeNumber ?? 0) < ($1.seasonNumber ?? 1, $1.episodeNumber ?? 0) })
        else { return (1, item.episodesWatched + 1) }
        return (last.seasonNumber ?? 1, (last.episodeNumber ?? 0) + 1)
    }

    // MARK: - Delete
    func delete(_ item: MediaItem, context: ModelContext) throws {
        context.deleteTimelineEvents(for: item.id)
        context.delete(item)
        try context.save()
        load(context: context)
    }
}
