import SwiftUI
import SwiftData

@main
struct ChronicleApp: App {

    @State private var appState: AppState
    @State private var router   = AppRouter()

    let container: ModelContainer

    init() {
        let appState = AppState()
        _appState = State(initialValue: appState)

        // Build the full SwiftData schema
        let schema = Schema([
            UserProfile.self,
            TimelineEvent.self,
            Book.self,
            ReadingSession.self,
            BookNote.self,
            MediaItem.self,
            WatchSession.self,
            JournalEntry.self,
            JournalAttachment.self,
            Habit.self,
            HabitCompletion.self,
            Goal.self,
            Milestone.self,
            FocusSession.self,
            BrainItem.self,
            Achievement.self,
            DailyQuest.self,
        ])

        let config = ModelConfiguration(
            "Chronicle",
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true
        )

        do {
            container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("❌ SwiftData ModelContainer creation failed: \(error)")
        }

        // Wire up dependency container
        Task { @MainActor [container] in
            DependencyContainer.shared.configure(modelContext: container.mainContext)
            ModuleRegistry.shared.registerDefaults()
            // Refresh daily quests on every cold launch
            DailyQuestService.shared.refreshIfNeeded(context: container.mainContext)
            // Wire AppState into XPService for level-up overlay
            XPService.shared.appState = appState
        }

        // Register notification categories for habit reminders
        HabitNotificationService.shared.registerCategories()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(router)
                .environment(ModuleRegistry.shared)
                .modelContainer(container)
                .preferredColorScheme(appState.colorScheme)
                .tint(appState.accentColor)
                .onOpenURL { url in
                    router.handle(deepLink: url)
                }
        }
    }
}
