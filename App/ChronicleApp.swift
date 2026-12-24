import SwiftUI
import SwiftData
import UserNotifications

@main
struct ChronicleApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var appState = AppState()
    @State private var router   = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(router)
                .preferredColorScheme(appState.colorScheme)
                .tint(appState.accentColor)
        }
        .modelContainer(Persistence.container)
    }
}

/// Handles taps on habit reminders.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        HabitNotificationService.shared.registerCategories()
        #if DEBUG
        restoreDevelopmentBackup()
        #endif
        return true
    }

    #if DEBUG
    /// Start with `CHRONICLE_BACKUP=/path/to/backup.json` to fill the simulator with data.
    /// It replaces everything in the app.
    private func restoreDevelopmentBackup() {
        guard let path = ProcessInfo.processInfo.environment["CHRONICLE_BACKUP"],
              let data = FileManager.default.contents(atPath: path) else { return }
        do {
            try BackupService.restore(BackupService.read(data), context: Persistence.container.mainContext)
            UserDefaults.standard.set(true, forKey: "chronicle.onboarded")
        } catch {
            print("CHRONICLE_BACKUP: \(error.localizedDescription)")
        }
    }
    #endif

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == "MARK_DONE",
              let raw = response.notification.request.content.userInfo["habitID"] as? String,
              let id = UUID(uuidString: raw) else { return }
        await MainActor.run {
            let context = Persistence.container.mainContext
            let vm = HabitsViewModel()
            vm.load(context: context)
            guard let habit = vm.habits.first(where: { $0.id == id }), !habit.isCompletedToday else { return }
            try? vm.toggleToday(habit, context: context)
            WidgetSnapshotWriter.write(context: context)
        }
    }
}
