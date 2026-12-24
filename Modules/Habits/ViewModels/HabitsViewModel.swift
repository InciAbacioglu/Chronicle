import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class HabitsViewModel {

    var habits: [Habit] = []
    var showAddHabit = false
    var editingHabit: Habit? = nil

    // MARK: - New habit form
    var newName      = ""
    var newIcon      = "circle.fill"
    var newColorHex  = "8B5CF6"
    var newFrequency = HabitFrequency.daily
    var newCategory  = ""
    var newReminder: Date? = nil
    var newTargetCount = 1

    // MARK: - Stats
    var todayCompleted:   Int { habits.filter(\.isCompletedToday).count }
    var todayTotal:       Int { habits.filter { !$0.isArchived }.count }
    var todayProgress:    Double { todayTotal > 0 ? Double(todayCompleted) / Double(todayTotal) : 0 }
    var longestStreak:    Int { habits.map(\.longestStreak).max() ?? 0 }
    var totalCompletions: Int { habits.reduce(0) { $0 + $1.totalCompletions } }

    var activeHabits:   [Habit] { habits.filter { !$0.isArchived } }
    var archivedHabits: [Habit] { habits.filter(\.isArchived) }

    // MARK: - Load
    func load(context: ModelContext) {
        do {
            habits = try context.fetch(FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.order)]))
        } catch { print("Habits load error:", error) }
    }

    // MARK: - Complete today
    func toggleToday(_ habit: Habit, context: ModelContext) throws {
        let wasCompleted = habit.isCompletedToday
        if habit.isCompletedToday {
            // Undo: remove today's completions
            let todayStart = Date.now.startOfDay
            let todayEnd   = Calendar.current.date(byAdding: .day, value: 1, to: todayStart)!
            let toDelete   = habit.completions.filter { $0.completedAt >= todayStart && $0.completedAt < todayEnd }
            toDelete.forEach { context.delete($0) }
            habit.streak = max(0, habit.streak - 1)
        } else {
            let completion = HabitCompletion(habitID: habit.id)
            context.insert(completion)
            habit.totalCompletions += 1
            habit.recalculateStreak()

            // Timeline event
            let event = TimelineEvent(
                sourceModuleID: "habits",
                sourceEntityID: habit.id,
                eventType: .habitCompleted,
                title: "Completed “\(habit.name)”"
            )
            context.insert(event)

            // Milestone events + streak XP bonuses
            let streakXP: XPAward? = habit.streak == 7   ? .habitStreak7
                                   : habit.streak == 30  ? .habitStreak30
                                   : habit.streak == 100 ? .habitStreak100
                                   : nil
            if streakXP != nil || habit.streak == 365 {
                let streakEvent = TimelineEvent(
                    sourceModuleID: "habits",
                    sourceEntityID: habit.id,
                    eventType: .habitStreak,
                    title: "\(habit.streak)-Day Streak: \(habit.name)! 🔥"
                )
                context.insert(streakEvent)
                ChronicleHapticsEngine.shared.playStreakMilestone()
            }
            if let bonus = streakXP,
               let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
                XPService.shared.award(bonus, to: profile, context: context)
            }
        }

        try context.save()
        load(context: context)

        // Award XP when completing (not when undoing)
        if !wasCompleted {
            if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
                XPService.shared.award(.habitCompleted, to: profile, context: context)
                XPService.shared.checkHabitsAchievements(
                    maxStreak: habits.map(\.streak).max() ?? 0,
                    profile: profile, context: context
                )
            }
            // Track daily quest progress
            let completedToday = habits.filter(\.isCompletedToday).count
            DailyQuestService.shared.trackProgress(type: "log_habit", by: 1, context: context)
            DailyQuestService.shared.trackProgress(type: "complete_habit", by: 1, context: context)
            if completedToday >= 5 {
                DailyQuestService.shared.trackProgress(type: "five_habits", by: 1, context: context)
            }
            // Perfect day check — fires at most once per day
            XPService.shared.checkPerfectDay(context: context)
        }
    }

    // MARK: - Create habit
    func createHabit(context: ModelContext) throws {
        guard !newName.isBlank else { return }

        let habit              = Habit(name: newName, icon: newIcon, colorHex: newColorHex, frequency: newFrequency)
        habit.category         = newCategory.isBlank ? nil : newCategory
        habit.reminderTime     = newReminder
        habit.targetCount      = newTargetCount
        habit.order            = habits.count

        context.insert(habit)
        try context.save()
        load(context: context)
        scheduleNotification(for: habit)
        resetForm()
        showAddHabit = false
        ChronicleAnimations.notification(.success)
    }

    // MARK: - Update reminder
    func updateReminder(_ time: Date?, for habit: Habit, context: ModelContext) throws {
        habit.reminderTime = time
        try context.save()
        if let time {
            Task { await HabitNotificationService.shared.schedule(habit: habit, at: time) }
        } else {
            HabitNotificationService.shared.cancel(habitID: habit.id.uuidString)
        }
    }

    // MARK: - Delete
    func delete(_ habit: Habit, context: ModelContext) throws {
        HabitNotificationService.shared.cancel(habitID: habit.id.uuidString)
        context.delete(habit)
        try context.save()
        load(context: context)
    }

    // MARK: - Archive
    func archive(_ habit: Habit, context: ModelContext) throws {
        habit.isArchived = true
        HabitNotificationService.shared.cancel(habitID: habit.id.uuidString)
        try context.save()
        load(context: context)
    }

    // MARK: - Refresh all notifications (call on app launch)
    func refreshAllNotifications() {
        Task { await HabitNotificationService.shared.scheduleAll(habits: habits) }
    }

    private func scheduleNotification(for habit: Habit) {
        guard let time = habit.reminderTime else { return }
        Task { await HabitNotificationService.shared.schedule(habit: habit, at: time) }
    }

    // MARK: - Heatmap data
    func heatmapData(for habit: Habit) -> [Date: Double] {
        let completionDates = Set(habit.completions.map { $0.completedAt.startOfDay })
        var result: [Date: Double] = [:]
        let today = Date.now.startOfDay
        for offset in 0..<140 {
            let day = Calendar.current.date(byAdding: .day, value: -offset, to: today)!
            result[day] = completionDates.contains(day) ? 1.0 : 0.0
        }
        return result
    }

    private func resetForm() {
        newName        = ""
        newIcon        = "circle.fill"
        newColorHex    = "8B5CF6"
        newFrequency   = .daily
        newCategory    = ""
        newReminder    = nil
        newTargetCount = 1
    }

    // MARK: - Icon picker options
    static let habitIcons = [
        "circle.fill", "star.fill", "heart.fill", "bolt.fill", "flame.fill",
        "drop.fill", "leaf.fill", "moon.fill", "sun.max.fill", "figure.walk",
        "figure.run", "bicycle", "dumbbell.fill", "book.fill", "pencil",
        "cup.and.saucer.fill", "fork.knife", "bed.double.fill", "brain.head.profile",
        "music.note", "guitars.fill", "paintbrush.fill", "camera.fill", "gamecontroller.fill",
        "laptopcomputer", "phone.fill", "envelope.fill", "person.2.fill", "house.fill",
    ]

    static let habitColors = [
        "8B5CF6", "6366F1", "3B82F6", "10B981", "F59E0B",
        "EF4444", "F97316", "EC4899", "06B6D4", "84CC16",
    ]
}
