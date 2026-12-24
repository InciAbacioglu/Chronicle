import Foundation
import SwiftData

// MARK: - Book Repository
protocol BookRepositoryProtocol: AnyObject {
    func search(query: String) async throws -> [Book]
    func fetchByISBN(_ isbn: String) async throws -> Book?
    func save(_ book: Book) async throws
    func updateStatus(_ bookID: UUID, status: ReadingStatus) async throws
    func delete(_ bookID: UUID) async throws
    func fetchAll() async throws -> [Book]
    func fetchByStatus(_ status: ReadingStatus) async throws -> [Book]
    func logSession(_ session: ReadingSession) async throws
}

// MARK: - Entertainment Repository
protocol EntertainmentRepositoryProtocol: AnyObject {
    func searchMovies(query: String) async throws -> [MediaItem]
    func searchShows(query: String) async throws -> [MediaItem]
    func searchAnime(query: String) async throws -> [MediaItem]
    func save(_ item: MediaItem) async throws
    func updateStatus(_ id: UUID, status: WatchStatus) async throws
    func delete(_ id: UUID) async throws
    func fetchAll(type: MediaType?) async throws -> [MediaItem]
    func logSession(_ session: WatchSession) async throws
}

// MARK: - Journal Repository
protocol JournalRepositoryProtocol: AnyObject {
    func save(_ entry: JournalEntry) async throws
    func update(_ entry: JournalEntry) async throws
    func delete(_ id: UUID) async throws
    func fetchAll() async throws -> [JournalEntry]
    func fetchEntry(for date: Date) async throws -> JournalEntry?
    func fetchByDateRange(from: Date, to: Date) async throws -> [JournalEntry]
    func moodHistory(last days: Int) async throws -> [MoodType]
}

// MARK: - Habit Repository
protocol HabitRepositoryProtocol: AnyObject {
    func save(_ habit: Habit) async throws
    func delete(_ id: UUID) async throws
    func fetchAll() async throws -> [Habit]
    func logCompletion(_ completion: HabitCompletion) async throws
    func completions(for habitID: UUID, in range: ClosedRange<Date>) async throws -> [HabitCompletion]
    func recalculateStreaks() async throws
}

// MARK: - Goal Repository
protocol GoalRepositoryProtocol: AnyObject {
    func save(_ goal: Goal) async throws
    func delete(_ id: UUID) async throws
    func fetchAll() async throws -> [Goal]
    func fetchByStatus(_ status: GoalStatus) async throws -> [Goal]
    func addMilestone(_ milestone: Milestone, to goalID: UUID) async throws
    func completeMilestone(_ milestoneID: UUID) async throws
    func updateProgress(_ goalID: UUID, progress: Double) async throws
}

// MARK: - Focus Repository
protocol FocusRepositoryProtocol: AnyObject {
    func save(_ session: FocusSession) async throws
    func update(_ session: FocusSession) async throws
    func fetchAll() async throws -> [FocusSession]
    func totalFocusTime(last days: Int) async throws -> Int   // seconds
    func weeklyStats() async throws -> [Date: Int]             // date → seconds
}

// MARK: - Brain Repository
protocol BrainRepositoryProtocol: AnyObject {
    func save(_ item: BrainItem) async throws
    func delete(_ id: UUID) async throws
    func fetchAll() async throws -> [BrainItem]
    func fetchByType(_ type: BrainItemType) async throws -> [BrainItem]
    func search(query: String) async throws -> [BrainItem]
    func archive(_ id: UUID) async throws
}

// MARK: - Timeline Repository
protocol TimelineRepositoryProtocol: AnyObject {
    func fetchEvents(for date: Date) async throws -> [TimelineEvent]
    func fetchEvents(from: Date, to: Date) async throws -> [TimelineEvent]
    func save(_ event: TimelineEvent) async throws
    func delete(_ id: UUID) async throws
}

// MARK: - Concrete SwiftData implementations (Phase 1 stubs — expanded in Phase 2)
final class SwiftDataBookRepository: BookRepositoryProtocol {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func search(query: String) async throws -> [Book] { [] }
    func fetchByISBN(_ isbn: String) async throws -> Book? { nil }
    func save(_ book: Book) async throws { context.insert(book); try context.save() }
    func updateStatus(_ bookID: UUID, status: ReadingStatus) async throws {}
    func delete(_ bookID: UUID) async throws {}
    func fetchAll() async throws -> [Book] {
        try context.fetch(FetchDescriptor<Book>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))
    }
    func fetchByStatus(_ status: ReadingStatus) async throws -> [Book] {
        let raw = status.rawValue
        return try context.fetch(FetchDescriptor<Book>(predicate: #Predicate { $0.status == raw }))
    }
    func logSession(_ session: ReadingSession) async throws { context.insert(session); try context.save() }
}

final class SwiftDataEntertainmentRepository: EntertainmentRepositoryProtocol {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func searchMovies(query: String) async throws -> [MediaItem] { [] }
    func searchShows(query: String) async throws -> [MediaItem]  { [] }
    func searchAnime(query: String) async throws -> [MediaItem]  { [] }
    func save(_ item: MediaItem) async throws { context.insert(item); try context.save() }
    func updateStatus(_ id: UUID, status: WatchStatus) async throws {}
    func delete(_ id: UUID) async throws {}
    func fetchAll(type: MediaType?) async throws -> [MediaItem] {
        if let type {
            let raw = type.rawValue
            return try context.fetch(FetchDescriptor<MediaItem>(predicate: #Predicate { $0.type == raw }))
        }
        return try context.fetch(FetchDescriptor<MediaItem>())
    }
    func logSession(_ session: WatchSession) async throws { context.insert(session); try context.save() }
}

final class SwiftDataJournalRepository: JournalRepositoryProtocol {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func save(_ entry: JournalEntry) async throws { context.insert(entry); try context.save() }
    func update(_ entry: JournalEntry) async throws { try context.save() }
    func delete(_ id: UUID) async throws {}
    func fetchAll() async throws -> [JournalEntry] {
        try context.fetch(FetchDescriptor<JournalEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)]))
    }
    func fetchEntry(for date: Date) async throws -> JournalEntry? {
        let start = date.startOfDay
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start)!
        return try context.fetch(FetchDescriptor<JournalEntry>(
            predicate: #Predicate { $0.date >= start && $0.date < end }
        )).first
    }
    func fetchByDateRange(from: Date, to: Date) async throws -> [JournalEntry] {
        try context.fetch(FetchDescriptor<JournalEntry>(
            predicate: #Predicate { $0.date >= from && $0.date <= to }
        ))
    }
    func moodHistory(last days: Int) async throws -> [MoodType] { [] }
}

final class SwiftDataHabitRepository: HabitRepositoryProtocol {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func save(_ habit: Habit) async throws { context.insert(habit); try context.save() }
    func delete(_ id: UUID) async throws {}
    func fetchAll() async throws -> [Habit] {
        try context.fetch(FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.order)]))
    }
    func logCompletion(_ completion: HabitCompletion) async throws { context.insert(completion); try context.save() }
    func completions(for habitID: UUID, in range: ClosedRange<Date>) async throws -> [HabitCompletion] { [] }
    func recalculateStreaks() async throws {}
}

final class SwiftDataGoalRepository: GoalRepositoryProtocol {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func save(_ goal: Goal) async throws { context.insert(goal); try context.save() }
    func delete(_ id: UUID) async throws {}
    func fetchAll() async throws -> [Goal] {
        try context.fetch(FetchDescriptor<Goal>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))
    }
    func fetchByStatus(_ status: GoalStatus) async throws -> [Goal] {
        let raw = status.rawValue
        return try context.fetch(FetchDescriptor<Goal>(predicate: #Predicate { $0.status == raw }))
    }
    func addMilestone(_ milestone: Milestone, to goalID: UUID) async throws { context.insert(milestone); try context.save() }
    func completeMilestone(_ milestoneID: UUID) async throws {}
    func updateProgress(_ goalID: UUID, progress: Double) async throws {}
}

final class SwiftDataFocusRepository: FocusRepositoryProtocol {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func save(_ session: FocusSession) async throws { context.insert(session); try context.save() }
    func update(_ session: FocusSession) async throws { try context.save() }
    func fetchAll() async throws -> [FocusSession] {
        try context.fetch(FetchDescriptor<FocusSession>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)]))
    }
    func totalFocusTime(last days: Int) async throws -> Int { 0 }
    func weeklyStats() async throws -> [Date: Int] { [:] }
}

final class SwiftDataBrainRepository: BrainRepositoryProtocol {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func save(_ item: BrainItem) async throws { context.insert(item); try context.save() }
    func delete(_ id: UUID) async throws {}
    func fetchAll() async throws -> [BrainItem] {
        try context.fetch(FetchDescriptor<BrainItem>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))
    }
    func fetchByType(_ type: BrainItemType) async throws -> [BrainItem] {
        let raw = type.rawValue
        return try context.fetch(FetchDescriptor<BrainItem>(predicate: #Predicate { $0.type == raw }))
    }
    func search(query: String) async throws -> [BrainItem] { [] }
    func archive(_ id: UUID) async throws {}
}

final class SwiftDataTimelineRepository: TimelineRepositoryProtocol {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func fetchEvents(for date: Date) async throws -> [TimelineEvent] {
        let start = date.startOfDay
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start)!
        return try context.fetch(FetchDescriptor<TimelineEvent>(
            predicate: #Predicate { $0.date >= start && $0.date < end },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        ))
    }
    func fetchEvents(from: Date, to: Date) async throws -> [TimelineEvent] {
        try context.fetch(FetchDescriptor<TimelineEvent>(
            predicate: #Predicate { $0.date >= from && $0.date <= to },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        ))
    }
    func save(_ event: TimelineEvent) async throws { context.insert(event); try context.save() }
    func delete(_ id: UUID) async throws {}
}
