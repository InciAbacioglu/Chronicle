import Foundation
import SwiftData

@Model
final class Habit {
    @Attribute(.unique) var id: UUID
    var name: String
    var icon: String                       // SF Symbol name
    var colorHex: String
    var category: String?
    var frequency: String                  // HabitFrequency.rawValue
    var customDays: [Int]                  // 0=Sunday … 6=Saturday
    var reminderTime: Date?
    var targetCount: Int
    var streak: Int
    var longestStreak: Int
    var totalCompletions: Int
    var isArchived: Bool
    var order: Int
    var createdAt: Date

    @Relationship(deleteRule: .cascade) var completions: [HabitCompletion]

    init(
        name: String,
        icon: String = "circle.fill",
        colorHex: String = "8B5CF6",
        frequency: HabitFrequency = .daily
    ) {
        self.id               = UUID()
        self.name             = name
        self.icon             = icon
        self.colorHex         = colorHex
        self.frequency        = frequency.rawValue
        self.customDays       = []
        self.targetCount      = 1
        self.streak           = 0
        self.longestStreak    = 0
        self.totalCompletions = 0
        self.isArchived       = false
        self.order            = 0
        self.createdAt        = .now
        self.completions      = []
    }

    var habitFrequency: HabitFrequency {
        HabitFrequency(rawValue: frequency) ?? .daily
    }

    func isCompleted(on date: Date) -> Bool {
        let target = date.startOfDay
        return completions.contains { $0.completedAt.startOfDay == target }
    }

    func completionCount(on date: Date) -> Int {
        let target = date.startOfDay
        return completions
            .filter { $0.completedAt.startOfDay == target }
            .reduce(0) { $0 + $1.count }
    }

    var isCompletedToday: Bool { isCompleted(on: .now) }

    var completionDates: [Date] {
        completions.map { $0.completedAt.startOfDay }
    }

    // MARK: - Schedule

    /// Custom habits are only due on their chosen days; the others can be done any day.
    func isScheduled(on date: Date) -> Bool {
        guard habitFrequency == .custom, !customDays.isEmpty else { return true }
        return customDays.contains(Calendar.current.component(.weekday, from: date) - 1)
    }

    /// Whether the habit still belongs on the list for `date`.
    func isDue(on date: Date) -> Bool {
        if isCompleted(on: date) { return true }
        guard habitFrequency == .weekly else { return isScheduled(on: date) }
        return !completions.contains {
            Calendar.current.isDate($0.completedAt, equalTo: date, toGranularity: .weekOfYear)
        }
    }

    // MARK: - Streak

    var streakUnit: String { habitFrequency == .weekly ? "week" : "day" }

    /// Works the streak out from the completions themselves. Today (or this week) only counts
    /// once it's done, but leaving it open doesn't break the streak yet.
    func recalculateStreak(asOf now: Date = .now) {
        let cal = Calendar.current
        let step: Calendar.Component = habitFrequency == .weekly ? .weekOfYear : .day
        func bucket(_ date: Date) -> Date { cal.dateInterval(of: step, for: date)?.start ?? date.startOfDay }

        let done = Set(completions.map { bucket($0.completedAt) })
        totalCompletions = completions.count
        guard var cursor = done.min() else { streak = 0; longestStreak = 0; return }

        let last = bucket(now)
        var run = 0, best = 0
        while cursor <= last {
            if done.contains(cursor) {
                run += 1
                best = max(best, run)
            } else if cursor != last && (step == .weekOfYear || isScheduled(on: cursor)) {
                run = 0
            }
            guard let next = cal.date(byAdding: step, value: 1, to: cursor) else { break }
            cursor = bucket(next)
        }
        streak = run
        longestStreak = best
    }
}

@Model
final class HabitCompletion {
    @Attribute(.unique) var id: UUID
    var habitID: UUID
    var completedAt: Date
    var count: Int
    var note: String?

    init(habitID: UUID, count: Int = 1, note: String? = nil) {
        self.id          = UUID()
        self.habitID     = habitID
        self.completedAt = .now
        self.count       = count
        self.note        = note
    }
}
