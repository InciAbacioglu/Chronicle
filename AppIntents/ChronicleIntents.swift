import AppIntents
import SwiftData
import SwiftUI

// ============================================================
// MARK: - App Shortcuts Provider
// ============================================================

struct ChronicleShortcuts: AppShortcutsProvider {

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartFocusIntent(),
            phrases: [
                "Start a focus session in \(.applicationName)",
                "Start \(.applicationName) focus",
                "Begin focus mode in \(.applicationName)",
            ],
            shortTitle: "Start Focus",
            systemImageName: "timer"
        )

        AppShortcut(
            intent: LogHabitIntent(),
            phrases: [
                "Log a habit in \(.applicationName)",
                "Mark habit done in \(.applicationName)",
                "Check off habit in \(.applicationName)",
            ],
            shortTitle: "Log Habit",
            systemImageName: "flame.fill"
        )

        AppShortcut(
            intent: AddBrainNoteIntent(),
            phrases: [
                "Save a note to \(.applicationName)",
                "Add note in \(.applicationName)",
                "Capture idea in \(.applicationName)",
            ],
            shortTitle: "Add Note",
            systemImageName: "lightbulb.fill"
        )

        AppShortcut(
            intent: OpenTodayJournalIntent(),
            phrases: [
                "Open today's journal in \(.applicationName)",
                "Write in journal in \(.applicationName)",
                "Journal entry in \(.applicationName)",
            ],
            shortTitle: "Today's Journal",
            systemImageName: "pencil.and.outline"
        )
    }
}

// ============================================================
// MARK: 1. Start Focus Intent
// ============================================================

struct StartFocusIntent: AppIntent {

    static let title: LocalizedStringResource = "Start Focus Session"
    static let description = IntentDescription("Start a timed focus session in Chronicle.")
    static let openAppWhenRun: Bool = true

    @Parameter(title: "Duration (minutes)", default: 25, inclusiveRange: (1, 240))
    var duration: Int

    @Parameter(title: "Session Type", default: .pomodoro)
    var sessionType: FocusTypeEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        // RootView picks this up as soon as the app is in front.
        UserDefaults.standard.set(
            "chronicle://focus/start?minutes=\(duration)&type=\(sessionType.rawValue)",
            forKey: AppRouter.pendingLinkKey)
        return .result()
    }
}

/// A fixed set of choices, so this is an `AppEnum`: its cases can be used as a parameter default.
enum FocusTypeEntity: String, AppEnum {
    case pomodoro, deepWork, study, custom

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Focus Type"
    static let caseDisplayRepresentations: [FocusTypeEntity: DisplayRepresentation] = [
        .pomodoro: "Pomodoro",
        .deepWork: "Deep Work",
        .study:    "Study",
        .custom:   "Custom",
    ]
}

// ============================================================
// MARK: 2. Log Habit Intent
// ============================================================

/// Lets Siri and Shortcuts offer the user's own habits.
struct HabitEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Habit"
    static let defaultQuery = HabitQuery()

    let id: UUID
    let name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct HabitQuery: EntityStringQuery {
    @MainActor
    private func habits(where matches: (Habit) -> Bool) -> [HabitEntity] {
        let all = (try? Persistence.container.mainContext.fetch(
            FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.order)]))) ?? []
        return all.filter { !$0.isArchived && matches($0) }.map { HabitEntity(id: $0.id, name: $0.name) }
    }

    @MainActor
    func entities(for identifiers: [UUID]) async throws -> [HabitEntity] {
        habits { identifiers.contains($0.id) }
    }
    @MainActor
    func entities(matching string: String) async throws -> [HabitEntity] {
        habits { $0.name.localizedCaseInsensitiveContains(string) }
    }
    @MainActor
    func suggestedEntities() async throws -> [HabitEntity] { habits { _ in true } }
}

struct LogHabitIntent: AppIntent {

    static let title: LocalizedStringResource = "Log a Habit"
    static let description = IntentDescription("Mark a habit as completed for today.")

    @Parameter(title: "Habit")
    var habit: HabitEntity

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = Persistence.container.mainContext
        let vm = HabitsViewModel()
        vm.load(context: context)
        guard let match = vm.habits.first(where: { $0.id == habit.id }) else {
            return .result(dialog: "I couldn't find that habit in Chronicle.")
        }
        guard !match.isCompletedToday else {
            return .result(dialog: "“\(match.name)” is already done today.")
        }
        try vm.toggleToday(match, context: context)
        WidgetSnapshotWriter.write(context: context)
        return .result(dialog: "Logged “\(match.name)”. Streak: \(match.streak).")
    }
}

// ============================================================
// MARK: 3. Add Brain Note Intent
// ============================================================

struct AddBrainNoteIntent: AppIntent {

    static let title: LocalizedStringResource = "Save a Note"
    static let description = IntentDescription("Save a note or idea to your Second Brain.")

    @Parameter(title: "Note")
    var noteTitle: String

    @Parameter(title: "Details")
    var content: String?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = Persistence.container.mainContext
        let vm = SecondBrainViewModel()
        vm.formTitle = noteTitle
        vm.formContent = content ?? ""
        try vm.save(context: context)
        WidgetSnapshotWriter.write(context: context)
        return .result(dialog: "Saved “\(noteTitle)” to your Second Brain.")
    }
}

// ============================================================
// MARK: 4. Open Today's Journal Intent
// ============================================================

struct OpenTodayJournalIntent: AppIntent {

    static let title: LocalizedStringResource = "Open Today's Journal"
    static let description = IntentDescription("Open Chronicle to write in today's journal entry.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set("chronicle://journal/new", forKey: AppRouter.pendingLinkKey)
        return .result()
    }
}

// ============================================================
// MARK: 5. Get Reading Stats Intent (for Shortcuts automation)
// ============================================================

struct GetReadingStatsIntent: AppIntent {

    static let title: LocalizedStringResource = "Get Reading Stats"
    static let description = IntentDescription("Returns how many pages you've read in the last 7 days.")

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let weekAgo = Date.now.addingTimeInterval(-7 * 86_400)
        let sessions = try Persistence.container.mainContext.fetch(
            FetchDescriptor<ReadingSession>(predicate: #Predicate { $0.startedAt >= weekAgo }))
        let pages = sessions.reduce(0) { $0 + $1.pagesRead }
        return .result(value: pages, dialog: "You've read \(pages) pages in the last 7 days.")
    }
}
