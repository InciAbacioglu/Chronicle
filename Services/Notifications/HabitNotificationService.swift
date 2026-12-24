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
        let existingIDs = habits.map { identifier(for: $0.id.uuidString) }
        center.removePendingNotificationRequests(withIdentifiers: existingIDs)

        for habit in habits where !habit.isArchived {
            guard let reminderTime = habit.reminderTime else { continue }
            await schedule(habit: habit, at: reminderTime)
        }
    }

    // MARK: - Schedule single habit
    func schedule(habit: Habit, at time: Date) async {
        guard await isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = habit.name
        content.body = streakMotivation(for: habit)
        content.sound = .default
        content.categoryIdentifier = "HABIT_REMINDER"
        content.userInfo = ["habitID": habit.id.uuidString]
        content.badge = 1

        let components = Calendar.current.dateComponents([.hour, .minute], from: time)

        let trigger: UNNotificationTrigger
        switch habit.habitFrequency {
        case .daily:
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        case .weekly, .custom:
            let days = habit.habitFrequency == .weekly ? [Calendar.current.component(.weekday, from: .now)] : habit.customDays.map { $0 + 1 }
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
        center.removePendingNotificationRequests(withIdentifiers: [identifier(for: habitID)])
    }

    // MARK: - Cancel all habit notifications
    func cancelAll() async {
        let pending = await center.pendingNotificationRequests()
        let habitIDs = pending
            .map(\.identifier)
            .filter { $0.hasPrefix("habit-reminder-") }
        center.removePendingNotificationRequests(withIdentifiers: habitIDs)
    }

    // MARK: - Motivational body text
    private func streakMotivation(for habit: Habit) -> String {
        switch habit.streak {
        case 0:       return "Start your streak today!"
        case 1...6:   return "\(habit.streak)-day streak — keep it going!"
        case 7...29:  return "\(habit.streak) days strong. Don't break the chain!"
        case 30...:   return "\(habit.streak)-day streak! You're unstoppable."
        default:      return "Time to complete your habit."
        }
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
