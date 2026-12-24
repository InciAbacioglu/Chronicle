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
    var newCustomDays: Set<Int> = [1, 2, 3, 4, 5]   // 0 = Sunday

    // MARK: - Stats
    var todayHabits:      [Habit] { activeHabits.filter { $0.isDue(on: .now) } }
    var laterHabits:      [Habit] { activeHabits.filter { !$0.isDue(on: .now) } }
    var todayCompleted:   Int { todayHabits.filter(\.isCompletedToday).count }
    var todayTotal:       Int { todayHabits.count }
    var todayProgress:    Double { todayTotal > 0 ? Double(todayCompleted) / Double(todayTotal) : 0 }
    var longestStreak:    Int { habits.map(\.longestStreak).max() ?? 0 }
    var totalCompletions: Int { habits.reduce(0) { $0 + $1.totalCompletions } }

    var activeHabits:   [Habit] { habits.filter { !$0.isArchived } }
    var archivedHabits: [Habit] { habits.filter(\.isArchived) }

    // MARK: - Load
    func load(context: ModelContext) {
        do {
            habits = try context.fetch(FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.order), SortDescriptor(\.createdAt)]))
            habits.forEach { $0.recalculateStreak() }
        } catch { print("Habits load error:", error) }
    }

    // MARK: - Complete today
    func toggleToday(_ habit: Habit, context: ModelContext) throws {
        if habit.isCompletedToday {
            try undoToday(habit, context: context)
        } else {
            try completeToday(habit, context: context)
        }
        load(context: context)

        let done = todayCompleted
        for type in ["log_habit", "complete_habit", "five_habits"] {
            DailyQuestService.shared.setProgress(type: type, to: done, context: context)
        }
    }

    private func completeToday(_ habit: Habit, context: ModelContext) throws {
        let previousBest = habit.longestStreak
        habit.completions.append(HabitCompletion(habitID: habit.id))
        habit.recalculateStreak()

        context.insert(TimelineEvent(
            sourceModuleID: "habits", sourceEntityID: habit.id,
            eventType: .habitCompleted, title: "Completed “\(habit.name)”"))

        // Streak bonuses are paid once, the first time this habit gets that far.
        let isRecord = habit.longestStreak > previousBest
        if isRecord, [7, 30, 100, 365].contains(habit.streak) {
            context.insert(TimelineEvent(
                sourceModuleID: "habits", sourceEntityID: habit.id, eventType: .habitStreak,
                title: "\(habit.streak)-\(habit.streakUnit) streak: \(habit.name) 🔥"))
            ChronicleHapticsEngine.shared.playStreakMilestone()
        }
        try context.save()

        guard let profile = context.userProfile else { return }
        XPService.shared.award(.habitCompleted, to: profile, context: context)
        if isRecord {
            switch habit.streak {
            case 7:   XPService.shared.award(.habitStreak7, to: profile, context: context)
            case 30:  XPService.shared.award(.habitStreak30, to: profile, context: context)
            case 100: XPService.shared.award(.habitStreak100, to: profile, context: context)
            default:  break
            }
        }
        if habit.habitFrequency != .weekly {
            XPService.shared.checkHabitsAchievements(maxStreak: habit.streak, profile: profile, context: context)
        }
        XPService.shared.checkPerfectDay(context: context)
    }

    private func undoToday(_ habit: Habit, context: ModelContext) throws {
        let today = habit.completions.filter { $0.completedAt.isToday }
        habit.completions.removeAll { $0.completedAt.isToday }
        today.forEach { context.delete($0) }
        habit.recalculateStreak()
        context.timelineEvents(for: habit.id)
            .filter { $0.date.isToday && $0.eventType == TimelineEventType.habitCompleted.rawValue }
            .forEach { context.delete($0) }
        try context.save()
        if let profile = context.userProfile {
            XPService.shared.revoke(.habitCompleted, from: profile, context: context)
        }
    }

    // MARK: - Create and edit
    func startAdding() {
        resetForm()
        showAddHabit = true
    }

    func startEditing(_ habit: Habit) {
        editingHabit  = habit
        newName       = habit.name
        newIcon       = habit.icon
        newColorHex   = habit.colorHex
        newFrequency  = habit.habitFrequency
        newCustomDays = Set(habit.customDays)
        newCategory   = habit.category ?? ""
        newReminder   = habit.reminderTime
        showAddHabit  = true
    }

    var isFormValid: Bool {
        !newName.isBlank && (newFrequency != .custom || !newCustomDays.isEmpty)
    }

    func saveHabit(context: ModelContext) throws {
        guard isFormValid else { return }
        let habit = editingHabit ?? Habit(name: newName)
        habit.name         = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        habit.icon         = newIcon
        habit.colorHex     = newColorHex
        habit.frequency    = newFrequency.rawValue
        habit.customDays   = newFrequency == .custom ? newCustomDays.sorted() : []
        habit.category     = newCategory.isBlank ? nil : newCategory
        habit.reminderTime = newReminder
        if editingHabit == nil {
            habit.order = (habits.map(\.order).max() ?? -1) + 1
            context.insert(habit)
        }
        try context.save()
        updateNotification(for: habit)
        load(context: context)
        resetForm()
        showAddHabit = false
        ChronicleAnimations.notification(.success)
    }

    // MARK: - Delete
    func delete(_ habit: Habit, context: ModelContext) throws {
        HabitNotificationService.shared.cancel(habitID: habit.id.uuidString)
        context.deleteTimelineEvents(for: habit.id)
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

    func unarchive(_ habit: Habit, context: ModelContext) throws {
        habit.isArchived = false
        try context.save()
        updateNotification(for: habit)
        load(context: context)
    }

    private func updateNotification(for habit: Habit) {
        guard let time = habit.reminderTime else {
            HabitNotificationService.shared.cancel(habitID: habit.id.uuidString)
            return
        }
        Task {
            guard await HabitNotificationService.shared.requestPermission() else { return }
            await HabitNotificationService.shared.schedule(habit: habit, at: time)
        }
    }

    // MARK: - Heatmap data
    func heatmapData(for habit: Habit) -> [Date: Double] {
        let completionDates = Set(habit.completions.map { $0.completedAt.startOfDay })
        var result: [Date: Double] = [:]
        let today = Date.now.startOfDay
        for offset in 0..<140 {
            guard let day = Calendar.current.date(byAdding: .day, value: -offset, to: today) else { continue }
            result[day] = completionDates.contains(day) ? 1.0 : 0.0
        }
        return result
    }

    func resetForm() {
        editingHabit   = nil
        newName        = ""
        newIcon        = "circle.fill"
        newColorHex    = "8B5CF6"
        newFrequency   = .daily
        newCategory    = ""
        newReminder    = nil
        newCustomDays  = [1, 2, 3, 4, 5]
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
