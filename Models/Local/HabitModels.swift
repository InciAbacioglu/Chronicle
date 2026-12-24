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

    func recalculateStreak() {
        var current = 0
        var date = Date.now.startOfDay
        while isCompleted(on: date) {
            current += 1
            date = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
        }
        streak = current
        if current > longestStreak { longestStreak = current }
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
