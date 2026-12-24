import Foundation
import SwiftData

/// The one SwiftData store, shared by the app's screens and its Siri actions.
@MainActor
enum Persistence {

    static let models: [any PersistentModel.Type] = [
        UserProfile.self, TimelineEvent.self,
        Book.self, ReadingSession.self, BookNote.self,
        MediaItem.self, WatchSession.self,
        JournalEntry.self, JournalAttachment.self,
        Habit.self, HabitCompletion.self,
        Goal.self, Milestone.self,
        FocusSession.self, BrainItem.self,
        Achievement.self, DailyQuest.self,
    ]

    static let container: ModelContainer = {
        do { return try makeContainer() }
        catch { fatalError("SwiftData container could not be created: \(error)") }
    }()

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(models)
        // Local only. `.none` keeps SwiftData from looking for an iCloud container.
        let config = ModelConfiguration(
            inMemory ? UUID().uuidString : "Chronicle",
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            allowsSave: true,
            // The widgets get their own small file, so the diary stays out of the shared folder.
            groupContainer: .none,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [config])
    }

    /// Everything that has to happen when the app opens or comes back to the front.
    static func refresh(context: ModelContext) {
        repairOrphans(context: context)
        ((try? context.fetch(FetchDescriptor<Habit>())) ?? []).forEach { $0.recalculateStreak() }
        XPService.shared.registerActiveDay(context: context)
        DailyQuestService.shared.refreshIfNeeded(context: context)
        try? context.save()
        WidgetSnapshotWriter.write(context: context)
    }

    /// Early versions saved completions, sessions, notes and milestones without attaching them
    /// to their habit, book, show or goal. This attaches the ones that were left behind.
    static func repairOrphans(context: ModelContext) {
        func all<T: PersistentModel>(_ type: T.Type) -> [T] { (try? context.fetch(FetchDescriptor<T>())) ?? [] }

        let habits = all(Habit.self)
        let ownedCompletions = Set(habits.flatMap(\.completions).map(\.id))
        for child in all(HabitCompletion.self) where !ownedCompletions.contains(child.id) {
            habits.first { $0.id == child.habitID }?.completions.append(child)
        }

        let books = all(Book.self)
        let ownedSessions = Set(books.flatMap(\.sessions).map(\.id))
        for child in all(ReadingSession.self) where !ownedSessions.contains(child.id) {
            books.first { $0.id == child.bookID }?.sessions.append(child)
        }
        let ownedNotes = Set(books.flatMap(\.notes).map(\.id))
        for child in all(BookNote.self) where !ownedNotes.contains(child.id) {
            books.first { $0.id == child.bookID }?.notes.append(child)
        }

        let media = all(MediaItem.self)
        let ownedWatches = Set(media.flatMap(\.watchSessions).map(\.id))
        for child in all(WatchSession.self) where !ownedWatches.contains(child.id) {
            media.first { $0.id == child.mediaItemID }?.watchSessions.append(child)
        }

        let goals = all(Goal.self)
        let ownedMilestones = Set(goals.flatMap(\.milestones).map(\.id))
        for child in all(Milestone.self) where !ownedMilestones.contains(child.id) {
            goals.first { $0.id == child.goalID }?.milestones.append(child)
        }
    }

    /// Deletes every record. Used by "Erase All Data" and before restoring a backup.
    static func eraseAll(context: ModelContext) throws {
        func wipe<T: PersistentModel>(_ type: T.Type) throws {
            try context.fetch(FetchDescriptor<T>()).forEach { context.delete($0) }
        }
        // Parents first: their children go with them.
        try wipe(Habit.self); try wipe(Book.self); try wipe(MediaItem.self)
        try wipe(Goal.self); try wipe(JournalEntry.self)
        try context.save()
        try wipe(HabitCompletion.self); try wipe(ReadingSession.self); try wipe(BookNote.self)
        try wipe(WatchSession.self); try wipe(Milestone.self); try wipe(JournalAttachment.self)
        try wipe(FocusSession.self); try wipe(BrainItem.self); try wipe(TimelineEvent.self)
        try wipe(Achievement.self); try wipe(DailyQuest.self); try wipe(UserProfile.self)
        try context.save()
        UserDefaults.standard.removeObject(forKey: XPService.lastPerfectDayKey)
        WidgetSnapshotWriter.write(context: context)
    }
}

// MARK: - Small helpers shared by the view models
extension ModelContext {
    var userProfile: UserProfile? { try? fetch(FetchDescriptor<UserProfile>()).first }

    func timelineEvents(for entityID: UUID) -> [TimelineEvent] {
        (try? fetch(FetchDescriptor<TimelineEvent>(
            predicate: #Predicate { $0.sourceEntityID == entityID }
        ))) ?? []
    }

    func hasTimelineEvent(_ type: TimelineEventType, for entityID: UUID) -> Bool {
        timelineEvents(for: entityID).contains { $0.eventType == type.rawValue }
    }

    func deleteTimelineEvents(for entityID: UUID) {
        timelineEvents(for: entityID).forEach { delete($0) }
    }
}
