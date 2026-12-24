import Foundation
import SwiftData

/// Writes everything to one JSON file and reads it back. The data only lives on this phone,
/// so this file is how it moves to another one.
@MainActor
enum BackupService {

    static let currentVersion = 1

    struct Backup: Codable {
        var version = BackupService.currentVersion
        var app = "Chronicle"
        var exportedAt = Date.now
        var profile: Profile?
        var books: [BookRecord] = []
        var media: [MediaRecord] = []
        var journal: [JournalRecord] = []
        var habits: [HabitRecord] = []
        var goals: [GoalRecord] = []
        var focus: [FocusRecord] = []
        var brain: [BrainRecord] = []
        var timeline: [EventRecord] = []
        var achievements: [AchievementRecord] = []
    }

    struct Profile: Codable {
        var username, displayName, bio: String
        var avatar: Data?
        var interests: [String]
        var xp, level, streakDays, longestStreak: Int
        var createdAt: Date
        var lastActiveDate: Date?
        var accentColorID: String
        var yearReadingGoal: Int
    }
    struct BookRecord: Codable {
        var id: UUID
        var googleBooksID, openLibraryID, isbn: String?
        var title: String
        var authors: [String]
        var cover: Data?
        var coverURL: String?
        var genres: [String]
        var pageCount: Int?
        var publishedDate, desc: String?
        var status: String
        var startedAt, finishedAt: Date?
        var currentPage: Int
        var rating: Double?
        var review: String?
        var isFavorite: Bool
        var createdAt, updatedAt: Date
        var sessions: [Session]
        var notes: [Note]
        struct Session: Codable { var startedAt: Date; var endedAt: Date?; var startPage, endPage: Int; var notes: String? }
        struct Note: Codable { var page: Int?; var content, type: String; var createdAt: Date }
    }
    struct MediaRecord: Codable {
        var id: UUID
        var tmdbID, anilistID: Int?
        var type, title: String
        var posterURL: String?
        var genres: [String]
        var releaseDate, overview: String?
        var status: String
        var rating: Double?
        var review: String?
        var isFavorite: Bool
        var startedAt, completedAt: Date?
        var totalEpisodes, totalSeasons: Int?
        var episodesWatched: Int
        var runtime: Int?
        var createdAt, updatedAt: Date
        var sessions: [Session]
        struct Session: Codable { var watchedAt: Date; var durationMinutes, episodeNumber, seasonNumber: Int? }
    }
    struct JournalRecord: Codable {
        var id: UUID
        var date: Date
        var title: String?
        var content: String
        var mood: String?
        var moodIntensity: Double?
        var locationName: String?
        var isFavorite, isPrivate: Bool
        var createdAt, updatedAt: Date
    }
    struct HabitRecord: Codable {
        var id: UUID
        var name, icon, colorHex: String
        var category: String?
        var frequency: String
        var customDays: [Int]
        var reminderTime: Date?
        var isArchived: Bool
        var order: Int
        var createdAt: Date
        var completions: [Date]
    }
    struct GoalRecord: Codable {
        var id: UUID
        var title: String
        var desc: String?
        var category, icon, colorHex: String
        var deadline: Date?
        var progressValue: Double
        var status: String
        var isPrivate: Bool
        var createdAt, updatedAt: Date
        var completedAt: Date?
        var milestones: [Step]
        struct Step: Codable { var title: String; var isCompleted: Bool; var completedAt: Date?; var order: Int }
    }
    struct FocusRecord: Codable {
        var id: UUID
        var title: String?
        var type: String
        var plannedDuration, actualDuration: Int
        var startedAt: Date
        var endedAt: Date?
        var wasCompleted: Bool
        var breaksTaken: Int
    }
    struct BrainRecord: Codable {
        var id: UUID
        var type, title: String
        var content, url: String?
        var tags: [String]
        var isPinned, isFavorite: Bool
        var archivedAt: Date?
        var createdAt, updatedAt: Date
    }
    struct EventRecord: Codable {
        var date: Date
        var sourceModuleID: String
        var sourceEntityID: UUID
        var eventType, title: String
        var subtitle: String?
        var isPrivate: Bool
    }
    struct AchievementRecord: Codable { var achievementID: String; var unlockedAt: Date }

    enum BackupError: LocalizedError {
        case notABackup, tooNew
        var errorDescription: String? {
            switch self {
            case .notABackup: return "This file isn't a Chronicle backup, or it is damaged. Nothing was changed."
            case .tooNew:     return "This backup was made by a newer version of Chronicle. Nothing was changed."
            }
        }
    }

    // MARK: - Export
    static func make(context: ModelContext) throws -> Data {
        var b = Backup()
        b.profile = context.userProfile.map {
            Profile(username: $0.username, displayName: $0.displayName, bio: $0.bio, avatar: $0.avatarData,
                    interests: $0.interests, xp: $0.xp, level: $0.level, streakDays: $0.streakDays,
                    longestStreak: $0.longestStreak, createdAt: $0.createdAt, lastActiveDate: $0.lastActiveDate,
                    accentColorID: $0.accentColorID, yearReadingGoal: $0.yearReadingGoal)
        }
        b.books = try context.fetch(FetchDescriptor<Book>()).map { x in
            BookRecord(id: x.id, googleBooksID: x.googleBooksID, openLibraryID: x.openLibraryID, isbn: x.isbn,
                       title: x.title, authors: x.authors, cover: x.coverData, coverURL: x.coverURL, genres: x.genres,
                       pageCount: x.pageCount, publishedDate: x.publishedDate, desc: x.desc, status: x.status,
                       startedAt: x.startedAt, finishedAt: x.finishedAt, currentPage: x.currentPage, rating: x.rating,
                       review: x.review, isFavorite: x.isFavorite, createdAt: x.createdAt, updatedAt: x.updatedAt,
                       sessions: x.sessions.map { .init(startedAt: $0.startedAt, endedAt: $0.endedAt, startPage: $0.startPage, endPage: $0.endPage, notes: $0.notes) },
                       notes: x.notes.map { .init(page: $0.page, content: $0.content, type: $0.type, createdAt: $0.createdAt) })
        }
        b.media = try context.fetch(FetchDescriptor<MediaItem>()).map { x in
            MediaRecord(id: x.id, tmdbID: x.tmdbID, anilistID: x.anilistID, type: x.type, title: x.title,
                        posterURL: x.posterURL, genres: x.genres, releaseDate: x.releaseDate, overview: x.overview,
                        status: x.status, rating: x.rating, review: x.review, isFavorite: x.isFavorite,
                        startedAt: x.startedAt, completedAt: x.completedAt, totalEpisodes: x.totalEpisodes,
                        totalSeasons: x.totalSeasons, episodesWatched: x.episodesWatched, runtime: x.runtime,
                        createdAt: x.createdAt, updatedAt: x.updatedAt,
                        sessions: x.watchSessions.map { .init(watchedAt: $0.watchedAt, durationMinutes: $0.durationMinutes, episodeNumber: $0.episodeNumber, seasonNumber: $0.seasonNumber) })
        }
        b.journal = try context.fetch(FetchDescriptor<JournalEntry>()).map {
            JournalRecord(id: $0.id, date: $0.date, title: $0.title, content: $0.content, mood: $0.mood,
                          moodIntensity: $0.moodIntensity, locationName: $0.locationName, isFavorite: $0.isFavorite,
                          isPrivate: $0.isPrivate, createdAt: $0.createdAt, updatedAt: $0.updatedAt)
        }
        b.habits = try context.fetch(FetchDescriptor<Habit>()).map {
            HabitRecord(id: $0.id, name: $0.name, icon: $0.icon, colorHex: $0.colorHex, category: $0.category,
                        frequency: $0.frequency, customDays: $0.customDays, reminderTime: $0.reminderTime,
                        isArchived: $0.isArchived, order: $0.order, createdAt: $0.createdAt,
                        completions: $0.completions.map(\.completedAt).sorted())
        }
        b.goals = try context.fetch(FetchDescriptor<Goal>()).map { x in
            GoalRecord(id: x.id, title: x.title, desc: x.desc, category: x.category, icon: x.icon, colorHex: x.colorHex,
                       deadline: x.deadline, progressValue: x.progressValue, status: x.status, isPrivate: x.isPrivate,
                       createdAt: x.createdAt, updatedAt: x.updatedAt, completedAt: x.completedAt,
                       milestones: x.milestones.map { .init(title: $0.title, isCompleted: $0.isCompleted, completedAt: $0.completedAt, order: $0.order) })
        }
        b.focus = try context.fetch(FetchDescriptor<FocusSession>()).filter { $0.endedAt != nil }.map {
            FocusRecord(id: $0.id, title: $0.sessionTitle, type: $0.type, plannedDuration: $0.plannedDuration,
                        actualDuration: $0.actualDuration, startedAt: $0.startedAt, endedAt: $0.endedAt,
                        wasCompleted: $0.wasCompleted, breaksTaken: $0.breaksTaken)
        }
        b.brain = try context.fetch(FetchDescriptor<BrainItem>()).map {
            BrainRecord(id: $0.id, type: $0.type, title: $0.title, content: $0.content, url: $0.url, tags: $0.tags,
                        isPinned: $0.isPinned, isFavorite: $0.isFavorite, archivedAt: $0.archivedAt,
                        createdAt: $0.createdAt, updatedAt: $0.updatedAt)
        }
        b.timeline = try context.fetch(FetchDescriptor<TimelineEvent>()).map {
            EventRecord(date: $0.date, sourceModuleID: $0.sourceModuleID, sourceEntityID: $0.sourceEntityID,
                        eventType: $0.eventType, title: $0.title, subtitle: $0.subtitle, isPrivate: $0.isPrivate)
        }
        b.achievements = try context.fetch(FetchDescriptor<Achievement>()).map {
            AchievementRecord(achievementID: $0.achievementID, unlockedAt: $0.unlockedAt)
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(b)
    }

    static func writeFile(context: ModelContext) throws -> URL {
        let day = Date.now.formatted(.iso8601.year().month().day())
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Chronicle-backup-\(day).json")
        try make(context: context).write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }

    // MARK: - Restore

    /// Reads the file completely before touching anything, so a bad file can't cost any data.
    static func read(_ data: Data) throws -> Backup {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        struct Header: Decodable { let app: String; let version: Int }
        guard let header = try? decoder.decode(Header.self, from: data), header.app == "Chronicle"
        else { throw BackupError.notABackup }
        guard header.version <= currentVersion else { throw BackupError.tooNew }
        guard let backup = try? decoder.decode(Backup.self, from: data) else { throw BackupError.notABackup }
        return backup
    }

    /// Replaces everything in the app with the backup.
    static func restore(_ b: Backup, context: ModelContext) throws {
        try Persistence.eraseAll(context: context)

        if let p = b.profile {
            let x = UserProfile(username: p.username, displayName: p.displayName, bio: p.bio,
                                interests: p.interests, accentColorID: p.accentColorID)
            x.avatarData = p.avatar; x.xp = p.xp; x.level = p.level
            x.streakDays = p.streakDays; x.longestStreak = p.longestStreak
            x.createdAt = p.createdAt; x.lastActiveDate = p.lastActiveDate; x.yearReadingGoal = p.yearReadingGoal
            context.insert(x)
        }
        for r in b.books {
            let x = Book(title: r.title, authors: r.authors, coverURL: r.coverURL, pageCount: r.pageCount, desc: r.desc)
            x.id = r.id; x.googleBooksID = r.googleBooksID; x.openLibraryID = r.openLibraryID; x.isbn = r.isbn
            x.coverData = r.cover; x.genres = r.genres; x.publishedDate = r.publishedDate; x.status = r.status
            x.startedAt = r.startedAt; x.finishedAt = r.finishedAt; x.currentPage = r.currentPage
            x.rating = r.rating; x.review = r.review; x.isFavorite = r.isFavorite
            x.createdAt = r.createdAt; x.updatedAt = r.updatedAt
            context.insert(x)
            for s in r.sessions {
                let c = ReadingSession(bookID: r.id, startPage: s.startPage, endPage: s.endPage)
                c.startedAt = s.startedAt; c.endedAt = s.endedAt; c.notes = s.notes
                x.sessions.append(c)
            }
            for n in r.notes {
                let c = BookNote(bookID: r.id, content: n.content, type: NoteType(rawValue: n.type) ?? .note, page: n.page)
                c.createdAt = n.createdAt
                x.notes.append(c)
            }
        }
        for r in b.media {
            let x = MediaItem(title: r.title, type: MediaType(rawValue: r.type) ?? .movie, posterURL: r.posterURL, overview: r.overview)
            x.id = r.id; x.tmdbID = r.tmdbID; x.anilistID = r.anilistID; x.genres = r.genres; x.releaseDate = r.releaseDate
            x.status = r.status; x.rating = r.rating; x.review = r.review; x.isFavorite = r.isFavorite
            x.startedAt = r.startedAt; x.completedAt = r.completedAt; x.totalEpisodes = r.totalEpisodes
            x.totalSeasons = r.totalSeasons; x.episodesWatched = r.episodesWatched; x.runtime = r.runtime
            x.createdAt = r.createdAt; x.updatedAt = r.updatedAt
            context.insert(x)
            for s in r.sessions {
                let c = WatchSession(mediaItemID: r.id, episodeNumber: s.episodeNumber, seasonNumber: s.seasonNumber, durationMinutes: s.durationMinutes)
                c.watchedAt = s.watchedAt
                x.watchSessions.append(c)
            }
        }
        for r in b.journal {
            let x = JournalEntry(date: r.date, content: r.content)
            x.id = r.id; x.title = r.title; x.mood = r.mood; x.moodIntensity = r.moodIntensity
            x.locationName = r.locationName; x.isFavorite = r.isFavorite; x.isPrivate = r.isPrivate
            x.createdAt = r.createdAt; x.updatedAt = r.updatedAt
            context.insert(x)
        }
        for r in b.habits {
            let x = Habit(name: r.name, icon: r.icon, colorHex: r.colorHex, frequency: HabitFrequency(rawValue: r.frequency) ?? .daily)
            x.id = r.id; x.category = r.category; x.customDays = r.customDays; x.reminderTime = r.reminderTime
            x.isArchived = r.isArchived; x.order = r.order; x.createdAt = r.createdAt
            context.insert(x)
            for day in r.completions {
                let c = HabitCompletion(habitID: r.id)
                c.completedAt = day
                x.completions.append(c)
            }
            x.recalculateStreak()
        }
        for r in b.goals {
            let x = Goal(title: r.title, category: r.category, icon: r.icon, colorHex: r.colorHex)
            x.id = r.id; x.desc = r.desc; x.deadline = r.deadline; x.progressValue = r.progressValue; x.status = r.status
            x.isPrivate = r.isPrivate; x.createdAt = r.createdAt; x.updatedAt = r.updatedAt; x.completedAt = r.completedAt
            context.insert(x)
            for m in r.milestones {
                let c = Milestone(goalID: r.id, title: m.title, order: m.order)
                c.isCompleted = m.isCompleted; c.completedAt = m.completedAt
                x.milestones.append(c)
            }
        }
        for r in b.focus {
            let x = FocusSession(type: FocusType(rawValue: r.type) ?? .custom, plannedDuration: r.plannedDuration, title: r.title)
            x.id = r.id; x.actualDuration = r.actualDuration; x.startedAt = r.startedAt; x.endedAt = r.endedAt
            x.wasCompleted = r.wasCompleted; x.breaksTaken = r.breaksTaken
            context.insert(x)
        }
        for r in b.brain {
            let x = BrainItem(type: BrainItemType(rawValue: r.type) ?? .note, title: r.title, content: r.content, url: r.url, tags: r.tags)
            x.id = r.id; x.isPinned = r.isPinned; x.isFavorite = r.isFavorite; x.archivedAt = r.archivedAt
            x.createdAt = r.createdAt; x.updatedAt = r.updatedAt
            context.insert(x)
        }
        for r in b.timeline {
            guard let type = TimelineEventType(rawValue: r.eventType) else { continue }
            context.insert(TimelineEvent(date: r.date, sourceModuleID: r.sourceModuleID, sourceEntityID: r.sourceEntityID,
                                         eventType: type, title: r.title, subtitle: r.subtitle, isPrivate: r.isPrivate))
        }
        for r in b.achievements {
            let x = Achievement(achievementID: r.achievementID)
            x.unlockedAt = r.unlockedAt
            context.insert(x)
        }
        try context.save()
        Persistence.refresh(context: context)
    }
}
