import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class GoalsViewModel {

    var goals: [Goal] = []
    var showAddGoal = false
    var filter: GoalStatus? = nil

    // Form
    var formTitle    = ""
    var formDesc     = ""
    var formCategory = "Personal"
    var formDeadline: Date? = nil
    var formIcon     = "target"
    var formColorHex = "EF4444"
    var formIsPrivate = false

    // MARK: - Computed
    var activeGoals:    [Goal] { goals.filter { $0.goalStatus == .active } }
    var completedGoals: [Goal] { goals.filter { $0.goalStatus == .completed } }
    var overdueGoals:   [Goal] { activeGoals.filter(\.isOverdue) }

    var filtered: [Goal] {
        guard let f = filter else { return goals }
        return goals.filter { $0.goalStatus == f }
    }

    var overallProgress: Double {
        guard !activeGoals.isEmpty else { return 0 }
        return activeGoals.map(\.displayProgress).reduce(0, +) / Double(activeGoals.count)
    }

    // MARK: - Load
    func load(context: ModelContext) {
        do {
            goals = try context.fetch(
                FetchDescriptor<Goal>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
            )
        } catch { print("Goals load error:", error) }
    }

    // MARK: - Create
    func createGoal(context: ModelContext) throws {
        guard !formTitle.isBlank else { return }

        let goal        = Goal(title: formTitle, category: formCategory, icon: formIcon, colorHex: formColorHex)
        goal.desc       = formDesc.isBlank ? nil : formDesc
        goal.deadline   = formDeadline
        goal.isPrivate  = formIsPrivate

        context.insert(goal)

        let event = TimelineEvent(
            sourceModuleID: "goals",
            sourceEntityID: goal.id,
            eventType: .goalCreated,
            title: "New Goal: \(formTitle)",
            isPrivate: formIsPrivate
        )
        context.insert(event)
        try context.save()
        load(context: context)
        clearForm()
        showAddGoal = false
        ChronicleAnimations.notification(.success)

        // XP + quest tracking
        if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
            XPService.shared.award(points: 10, to: profile, context: context)
        }
        DailyQuestService.shared.trackProgress(type: "check_goals", context: context)
    }

    // MARK: - Add milestone
    func addMilestone(title: String, to goal: Goal, context: ModelContext) throws {
        guard !title.isBlank else { return }
        let order = (goal.milestones.map(\.order).max() ?? -1) + 1
        goal.milestones.append(Milestone(goalID: goal.id, title: title, order: order))
        goal.progressValue = goal.milestoneFraction
        if goal.goalStatus == .completed { reopen(goal) }
        try context.save()
        load(context: context)
    }

    // MARK: - Toggle milestone
    func toggleMilestone(_ milestone: Milestone, goal: Goal, context: ModelContext) throws {
        milestone.isCompleted.toggle()
        milestone.completedAt = milestone.isCompleted ? .now : nil
        goal.progressValue = goal.milestoneFraction
        goal.updatedAt = .now
        try context.save()

        if let profile = context.userProfile {
            if milestone.isCompleted {
                XPService.shared.award(.milestoneCompleted, to: profile, context: context)
                DailyQuestService.shared.trackProgress(type: "check_goals", context: context)
            } else {
                XPService.shared.revoke(.milestoneCompleted, from: profile, context: context)
            }
        }
        if goal.progressValue >= 1 {
            try complete(goal, context: context)
        } else if goal.goalStatus == .completed {
            reopen(goal)
            try context.save()
        }
        load(context: context)
    }

    // MARK: - Progress of goals without milestones
    func setProgress(_ value: Double, for goal: Goal, context: ModelContext) throws {
        goal.progressValue = min(1, max(0, value))
        goal.updatedAt = .now
        try context.save()
        load(context: context)
    }

    // MARK: - Status
    func complete(_ goal: Goal, context: ModelContext) throws {
        guard goal.goalStatus != .completed else { return }
        // A goal that is reopened and finished again doesn't pay twice.
        let isFirst = !context.hasTimelineEvent(.goalCompleted, for: goal.id)
        goal.goalStatus    = .completed
        goal.completedAt   = .now
        goal.progressValue = 1
        if isFirst {
            context.insert(TimelineEvent(
                sourceModuleID: "goals", sourceEntityID: goal.id, eventType: .goalCompleted,
                title: "Goal Achieved: \(goal.title)! 🏆", isPrivate: goal.isPrivate))
        }
        try context.save()
        load(context: context)
        ChronicleAnimations.notification(.success)
        if isFirst, let profile = context.userProfile {
            XPService.shared.award(.goalCompleted, to: profile, context: context)
            XPService.shared.checkGoalsAchievements(completedCount: completedGoals.count, profile: profile, context: context)
        }
    }

    func setStatus(_ status: GoalStatus, for goal: Goal, context: ModelContext) throws {
        if status == .completed { return try complete(goal, context: context) }
        reopen(goal, as: status)
        try context.save()
        load(context: context)
    }

    private func reopen(_ goal: Goal, as status: GoalStatus = .active) {
        goal.goalStatus  = status
        goal.completedAt = nil
        if !goal.milestones.isEmpty { goal.progressValue = goal.milestoneFraction }
    }

    // MARK: - Delete
    func delete(_ goal: Goal, context: ModelContext) throws {
        context.deleteTimelineEvents(for: goal.id)
        context.delete(goal)
        try context.save()
        load(context: context)
    }

    func clearForm() {
        formTitle    = ""
        formDesc     = ""
        formCategory = "Personal"
        formDeadline = nil
        formIcon     = "target"
        formColorHex = "EF4444"
        formIsPrivate = false
    }

    static let categories = ["Personal", "Career", "Health", "Finance", "Learning", "Relationships", "Creative", "Other"]
    static let icons = [
        "target", "star.fill", "trophy.fill", "flag.fill", "crown.fill",
        "bolt.fill", "heart.fill", "brain.head.profile", "briefcase.fill", "book.fill",
        "leaf.fill", "airplane", "house.fill", "dumbbell.fill", "lightbulb.fill",
    ]
}
