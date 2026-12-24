import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class JournalViewModel {

    var entries: [JournalEntry] = []
    var showEditor = false
    var editingEntry: JournalEntry? = nil
    var selectedDate: Date = .now
    var calendarMode = false

    // MARK: - Editor state
    var editorContent     = ""
    var editorTitle       = ""
    var editorMood: MoodType? = nil
    var editorLocation    = ""
    var editorIsPrivate   = false

    static let privateByDefaultKey = "chronicle.defaultJournalPrivate"

    // MARK: - Computed
    var todayEntry: JournalEntry? {
        entries.first { $0.date.isSameDay(as: .now) }
    }

    var moodHistory: [(Date, MoodType)] {
        entries.compactMap { e in
            guard let mood = e.moodType else { return nil }
            return (e.date, mood)
        }
        .sorted { $0.0 > $1.0 }
    }

    var thisMonthWordCount: Int {
        entries.filter { Calendar.current.isDate($0.date, equalTo: .now, toGranularity: .month) }.reduce(0) { $0 + $1.wordCount }
    }

    var totalEntries: Int { entries.count }

    var longestStreak: Int {
        guard !entries.isEmpty else { return 0 }
        let dates = Set(entries.map { $0.date.startOfDay }).sorted(by: >)
        var max = 1, current = 1
        for i in 1..<dates.count {
            let diff = Calendar.current.dateComponents([.day], from: dates[i], to: dates[i-1]).day ?? 0
            if diff == 1 { current += 1; if current > max { max = current } }
            else { current = 1 }
        }
        return max
    }

    func entriesOn(_ date: Date) -> [JournalEntry] {
        entries.filter { $0.date.isSameDay(as: date) }
    }

    func hasEntry(on date: Date) -> Bool {
        entries.contains { $0.date.isSameDay(as: date) }
    }

    func moodOn(_ date: Date) -> MoodType? {
        entries.first { $0.date.isSameDay(as: date) }?.moodType
    }

    // MARK: - Load
    func load(context: ModelContext) {
        do {
            entries = try context.fetch(
                FetchDescriptor<JournalEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
            )
        } catch { print("Journal load error:", error) }
    }

    // MARK: - Save
    func saveEntry(context: ModelContext) throws {
        let isNew = editingEntry == nil
        let entry: JournalEntry

        if let existing = editingEntry {
            existing.content       = editorContent
            existing.title         = editorTitle.isBlank ? nil : editorTitle
            existing.moodType      = editorMood
            existing.moodIntensity = editorMood?.intensity
            existing.wordCount     = editorContent.wordCount
            existing.updatedAt     = .now
            existing.locationName  = editorLocation.isBlank ? nil : editorLocation
            existing.isPrivate     = editorIsPrivate
            entry = existing
            for event in context.timelineEvents(for: existing.id) {
                event.isPrivate = editorIsPrivate
                event.title     = editorTitle.isBlank ? "Journal Entry" : editorTitle
                event.subtitle  = editorMood.map { "\($0.emoji) \($0.label)" }
            }
        } else {
            entry                  = JournalEntry(date: selectedDate, content: editorContent)
            entry.title            = editorTitle.isBlank ? nil : editorTitle
            entry.moodType         = editorMood
            entry.moodIntensity    = editorMood?.intensity
            entry.wordCount        = editorContent.wordCount
            if !editorLocation.isBlank { entry.locationName = editorLocation }
            entry.isPrivate        = editorIsPrivate
            context.insert(entry)

            // Timeline event
            let event = TimelineEvent(
                date: selectedDate,
                sourceModuleID: "journal",
                sourceEntityID: entry.id,
                eventType: .journalEntry,
                title: editorTitle.isBlank ? "Journal Entry" : editorTitle,
                subtitle: editorMood.map { "\($0.emoji) \($0.label)" },
                isPrivate: editorIsPrivate
            )
            context.insert(event)
        }

        try context.save()
        load(context: context)
        clearEditor()
        showEditor = false
        ChronicleAnimations.notification(.success)

        // Award XP and track quests for new entries only
        if isNew {
            if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
                XPService.shared.award(.journalEntry, to: profile, context: context)
                XPService.shared.checkJournalAchievements(streak: longestStreak, profile: profile, context: context)
            }
            DailyQuestService.shared.trackProgress(type: "journal_entry", context: context)
            // Perfect day check
            XPService.shared.checkPerfectDay(context: context)
        }
    }

    // MARK: - Delete
    func delete(_ entry: JournalEntry, context: ModelContext) throws {
        context.deleteTimelineEvents(for: entry.id)
        context.delete(entry)
        try context.save()
        load(context: context)
    }

    // MARK: - Open for editing
    func openEditor(entry: JournalEntry? = nil, date: Date = .now) {
        editingEntry    = entry
        selectedDate    = entry?.date ?? date
        editorContent   = entry?.content ?? ""
        editorTitle     = entry?.title ?? ""
        editorMood      = entry?.moodType
        editorLocation  = entry?.locationName ?? ""
        editorIsPrivate = entry?.isPrivate ?? UserDefaults.standard.bool(forKey: Self.privateByDefaultKey)
        showEditor      = true
    }

    func clearEditor() {
        editorContent  = ""
        editorTitle    = ""
        editorMood     = nil
        editorLocation = ""
        editingEntry   = nil
    }
}
