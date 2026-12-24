import UserNotifications
import SwiftUI

// MARK: - Habit Notification Service
/// Schedules and cancels local push notifications for habit reminders.
/// Call `scheduleAll(habits:)` whenever the habit list changes.
@MainActor
final class HabitNotificationService {

    static let shared = HabitNotificationService()
    private init() {}

    private let center = UNUserNotificationCenter.current()

    // Notification identifier prefix — one per habit
    private func identifier(for habitID: String) -> String {
        "habit-reminder-\(habitID)"
    }

    // MARK: - Request permission
    func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            return granted
        } catch {
            return false
        }
    }

    // MARK: - Check current status
    var isAuthorized: Bool {
        get async {
            let settings = await center.notificationSettings()
            return settings.authorizationStatus == .authorized
        }
    }

    // MARK: - Schedule all habits
    /// Cancels all existing habit notifications and reschedules them from scratch.
    func scheduleAll(habits: [Habit]) async {
        guard await isAuthorized else { return }

        // Cancel previous
        habits.forEach { cancel(habitID: $0.id.uuidString) }

        for habit in habits where !habit.isArchived {
            guard let reminderTime = habit.reminderTime else { continue }
            await schedule(habit: habit, at: reminderTime)
        }
    }

    // MARK: - Schedule single habit
    func schedule(habit: Habit, at time: Date) async {
        guard await isAuthorized else { return }
        cancel(habitID: habit.id.uuidString)

        let content = UNMutableNotificationContent()
        content.title = habit.name
        // The text is fixed when it is scheduled, so it can't mention the current streak.
        content.body = "Time for today's check-in."
        content.sound = .default
        content.categoryIdentifier = "HABIT_REMINDER"
        content.userInfo = ["habitID": habit.id.uuidString]

        let components = Calendar.current.dateComponents([.hour, .minute], from: time)

        let trigger: UNNotificationTrigger
        switch habit.habitFrequency {
        case .daily:
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        case .weekly, .custom:
            let days = habit.habitFrequency == .weekly ? [Calendar.current.component(.weekday, from: habit.createdAt)]
                : (habit.customDays.isEmpty ? Array(0...6) : habit.customDays).map { $0 + 1 }
            for weekday in days {
                var comps = components
                comps.weekday = weekday
                let weeklyTrigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
                let request = UNNotificationRequest(
                    identifier: "\(identifier(for: habit.id.uuidString))-\(weekday)",
                    content: content,
                    trigger: weeklyTrigger
                )
                try? await center.add(request)
            }
            return
        }

        let request = UNNotificationRequest(
            identifier: identifier(for: habit.id.uuidString),
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    // MARK: - Cancel single habit
    func cancel(habitID: String) {
        let base = identifier(for: habitID)
        center.removePendingNotificationRequests(withIdentifiers: [base] + (1...7).map { "\(base)-\($0)" })
    }

    // MARK: - Cancel all habit notifications
    func cancelAll() async {
        let pending = await center.pendingNotificationRequests()
        let habitIDs = pending
            .map(\.identifier)
            .filter { $0.hasPrefix("habit-reminder-") }
        center.removePendingNotificationRequests(withIdentifiers: habitIDs)
    }

    // MARK: - Focus sessions
    private static let focusID = "focus-session-end"

    /// Tells the user a session is over even when the app is in the background.
    func scheduleFocusEnd(in seconds: Int, label: String) {
        guard seconds > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = "\(label) complete"
        content.body = "Nice work. Time for a break."
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: Self.focusID, content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false))
        Task {
            guard await requestPermission() else { return }
            try? await center.add(request)
        }
    }

    func cancelFocusEnd() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.focusID])
    }
}

// MARK: - Notification categories (register once at app start)
extension HabitNotificationService {
    /// Call once in ChronicleApp.init() or AppDelegate
    func registerCategories() {
        let completeAction = UNNotificationAction(
            identifier: "MARK_DONE",
            title: "Mark Done",
            options: [.foreground]
        )
        let skipAction = UNNotificationAction(
            identifier: "SKIP",
            title: "Skip",
            options: [.destructive]
        )
        let category = UNNotificationCategory(
            identifier: "HABIT_REMINDER",
            actions: [completeAction, skipAction],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }
}
