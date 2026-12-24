import SwiftUI

// MARK: - Module stubs (Phase 1 scaffolding — full implementation in Phase 2)
// Each module conforms to ChronicleModule and will be expanded with real views.

final class BooksModule: ChronicleModule {
    static let id: ModuleID   = "books"
    static let displayName    = "Books"
    static let description    = "Track your reading journey"
    static let icon           = "book.fill"
    static let accentColor    = ChronicleColors.books
    var isEnabled: Bool       = true

    func makeLibraryView() -> AnyView { AnyView(BooksLibraryView()) }
    func makeCaptureView(dismiss: @escaping () -> Void) -> AnyView {
        AnyView(QuickBookCapture())
    }
    func timelineEvents(for date: Date) async -> [TimelineEvent] { [] }
}

final class EntertainmentModule: ChronicleModule {
    static let id: ModuleID   = "entertainment"
    static let displayName    = "Entertainment"
    static let description    = "Movies, shows, anime & games"
    static let icon           = "film.fill"
    static let accentColor    = ChronicleColors.entertainment
    var isEnabled: Bool       = true

    func makeLibraryView() -> AnyView { AnyView(EntertainmentLibraryView()) }
    func makeCaptureView(dismiss: @escaping () -> Void) -> AnyView {
        AnyView(QuickMediaCapture())
    }
    func timelineEvents(for date: Date) async -> [TimelineEvent] { [] }
}

final class JournalModule: ChronicleModule {
    static let id: ModuleID   = "journal"
    static let displayName    = "Journal"
    static let description    = "Daily reflections and memories"
    static let icon           = "pencil.and.outline"
    static let accentColor    = ChronicleColors.journal
    var isEnabled: Bool       = true

    func makeLibraryView() -> AnyView { AnyView(JournalLibraryView()) }
    func makeCaptureView(dismiss: @escaping () -> Void) -> AnyView {
        AnyView(QuickJournalCapture())
    }
    func timelineEvents(for date: Date) async -> [TimelineEvent] { [] }
}

final class HabitsModule: ChronicleModule {
    static let id: ModuleID   = "habits"
    static let displayName    = "Habits"
    static let description    = "Build lasting routines"
    static let icon           = "flame.fill"
    static let accentColor    = ChronicleColors.habits
    var isEnabled: Bool       = true

    func makeLibraryView() -> AnyView { AnyView(HabitsLibraryView()) }
    func makeCaptureView(dismiss: @escaping () -> Void) -> AnyView {
        AnyView(QuickHabitCapture())
    }
    func timelineEvents(for date: Date) async -> [TimelineEvent] { [] }
}

final class GoalsModule: ChronicleModule {
    static let id: ModuleID   = "goals"
    static let displayName    = "Goals"
    static let description    = "Track what matters most"
    static let icon           = "target"
    static let accentColor    = ChronicleColors.goals
    var isEnabled: Bool       = true

    func makeLibraryView() -> AnyView { AnyView(GoalsLibraryView()) }
    func makeCaptureView(dismiss: @escaping () -> Void) -> AnyView {
        AnyView(QuickGoalCapture())
    }
    func timelineEvents(for date: Date) async -> [TimelineEvent] { [] }
}

final class FocusModule: ChronicleModule {
    static let id: ModuleID   = "focus"
    static let displayName    = "Focus"
    static let description    = "Deep work and study sessions"
    static let icon           = "timer"
    static let accentColor    = ChronicleColors.focus
    var isEnabled: Bool       = true

    func makeLibraryView() -> AnyView { AnyView(FocusLibraryView()) }
    func makeCaptureView(dismiss: @escaping () -> Void) -> AnyView {
        AnyView(QuickFocusCapture())
    }
    func timelineEvents(for date: Date) async -> [TimelineEvent] { [] }
}

final class SecondBrainModule: ChronicleModule {
    static let id: ModuleID   = "brain"
    static let displayName    = "Second Brain"
    static let description    = "Notes, ideas, and links"
    static let icon           = "lightbulb.fill"
    static let accentColor    = ChronicleColors.brain
    var isEnabled: Bool       = true

    func makeLibraryView() -> AnyView { AnyView(BrainLibraryView()) }
    func makeCaptureView(dismiss: @escaping () -> Void) -> AnyView {
        AnyView(QuickBrainCapture())
    }
    func timelineEvents(for date: Date) async -> [TimelineEvent] { [] }
}
