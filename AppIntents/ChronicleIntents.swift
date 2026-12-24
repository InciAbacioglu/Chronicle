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

    @Parameter(title: "Duration (minutes)", default: 25)
    var duration: Int

    @Parameter(title: "Session Type", default: .pomodoro)
    var sessionType: FocusTypeEntity

    func perform() async throws -> some IntentResult {
        // Mirror the same UserDefaults keys that CaptureView / FocusHomeView.applyPendingFocusIntent() reads
        let seconds = duration * 60
        UserDefaults.standard.set(seconds, forKey: "chronicle.pendingFocusDuration")
        UserDefaults.standard.set(sessionType.focusType.rawValue, forKey: "chronicle.pendingFocusType")
        // openAppWhenRun: true → Chronicle launches and FocusHomeView picks up the pending intent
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

    var focusType: FocusType {
        switch self {
        case .pomodoro: .pomodoro
        case .deepWork: .deepWork
        case .study:    .study
        case .custom:   .custom
        }
    }
}

// ============================================================
// MARK: 2. Log Habit Intent
// ============================================================

struct LogHabitIntent: AppIntent {

    static let title: LocalizedStringResource = "Log a Habit"
    static let description = IntentDescription("Mark a habit as completed for today.")
    static let openAppWhenRun: Bool = false

    @Parameter(title: "Habit Name")
    var habitName: String?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        // TODO: Access SwiftData via App Group container to find the habit and log completion
        // For now return a dialog
        if let name = habitName {
            return .result(dialog: "✅ Logged “\(name)” for today!")
        } else {
            return .result(dialog: "Open Chronicle to log your habits.")
        }
    }
}

// ============================================================
// MARK: 3. Add Brain Note Intent
// ============================================================

struct AddBrainNoteIntent: AppIntent {

    static let title: LocalizedStringResource = "Save a Note"
    static let description = IntentDescription("Quickly capture a note or idea to your Second Brain.")
    static let openAppWhenRun: Bool = false

    @Parameter(title: "Note Title")
    var noteTitle: String

    @Parameter(title: "Content (optional)")
    var content: String?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        // TODO: Access SwiftData via App Group container and insert BrainItem
        // let container = try ModelContainer(for: BrainItem.self, configurations: .init(groupContainer: .identifier("group.com.yourapp.chronicle")))
        // let item = BrainItem(type: .note, title: noteTitle, content: content)
        // container.mainContext.insert(item)
        // try container.mainContext.save()
        return .result(dialog: "💡 Saved “\(noteTitle)” to your Second Brain!")
    }
}

// ============================================================
// MARK: 4. Open Today's Journal Intent
// ============================================================

struct OpenTodayJournalIntent: AppIntent {

    static let title: LocalizedStringResource = "Open Today's Journal"
    static let description = IntentDescription("Open Chronicle to write in today's journal entry.")
    static let openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        // Chronicle will open and the deep link handler navigates to journal
        return .result()
    }
}

// ============================================================
// MARK: 5. Get Reading Stats Intent (for Shortcuts automation)
// ============================================================

struct GetReadingStatsIntent: AppIntent {

    static let title: LocalizedStringResource = "Get Reading Stats"
    static let description = IntentDescription("Returns how many pages you've read this week.")
    static let openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        // TODO: Fetch from SwiftData App Group container
        let pagesThisWeek = 0 // placeholder
        return .result(value: pagesThisWeek,
                       dialog: "You've read \(pagesThisWeek) pages this week in Chronicle.")
    }
}
