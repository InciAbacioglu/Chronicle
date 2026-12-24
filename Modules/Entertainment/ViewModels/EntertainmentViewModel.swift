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
        guard !isLoadingTrending else { return }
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
            eventType: item.mediaType == .movie ? .movieWatched : .episodeWatched,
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
        DailyQuestService.shared.trackProgress(type: "log_media", context: context)
    }

    // MARK: - Update status
    func updateStatus(_ item: MediaItem, to status: WatchStatus, context: ModelContext) throws {
        item.watchStatus = status
        item.updatedAt   = .now
        if status == .watching   && item.startedAt == nil  { item.startedAt   = .now }
        if status == .completed  && item.completedAt == nil {
            item.completedAt = .now
            let event = TimelineEvent(
                sourceModuleID: "entertainment",
                sourceEntityID: item.id,
                eventType: item.mediaType == .movie ? .movieWatched : .showCompleted,
                title: item.mediaType == .movie
                    ? "Watched “\(item.title)”"
                    : "Finished “\(item.title)”"
            )
            context.insert(event)
            ChronicleAnimations.notification(.success)

            // XP for completion
            if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
                let award: XPAward = item.mediaType == .movie ? .movieWatched : .showCompleted
                XPService.shared.award(award, to: profile, context: context)
            }
        }
        try context.save()
        load(context: context)
    }

    // MARK: - Log episode
    func logEpisode(for item: MediaItem, season: Int?, episode: Int?, context: ModelContext) throws {
        let session = WatchSession(
            mediaItemID: item.id,
            episodeNumber: episode,
            seasonNumber: season,
            durationMinutes: item.runtime
        )
        context.insert(session)
        if let ep = episode { item.episodesWatched = max(item.episodesWatched, ep) }
        let event = TimelineEvent(
            sourceModuleID: "entertainment",
            sourceEntityID: item.id,
            eventType: .episodeWatched,
            title: "Watched \(item.title)\(episode != nil ? " S\(season ?? 1)E\(episode!)" : "")"
        )
        context.insert(event)
        try context.save()
        load(context: context)

        // XP for episode
        if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
            XPService.shared.award(.episodeLogged, to: profile, context: context)
        }
    }

    // MARK: - Delete
    func delete(_ item: MediaItem, context: ModelContext) throws {
        context.delete(item)
        try context.save()
        load(context: context)
    }
}
