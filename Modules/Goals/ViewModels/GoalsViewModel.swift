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
            title: "New Goal: \(formTitle)"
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
        let m       = Milestone(goalID: goal.id, title: title, order: goal.milestones.count)
        context.insert(m)
        try context.save()
        load(context: context)
    }

    // MARK: - Toggle milestone
    func toggleMilestone(_ milestone: Milestone, goal: Goal, context: ModelContext) throws {
        milestone.isCompleted = !milestone.isCompleted
        milestone.completedAt = milestone.isCompleted ? .now : nil

        // Recalculate goal progress
        let fraction  = Double(goal.completedMilestones) / Double(max(1, goal.milestones.count))
        goal.progressValue = fraction

        let justCompleted = fraction >= 1 && goal.goalStatus != .completed
        if justCompleted {
            goal.goalStatus  = .completed
            goal.completedAt = .now
            let event = TimelineEvent(
                sourceModuleID: "goals",
                sourceEntityID: goal.id,
                eventType: .goalCompleted,
                title: "Goal Achieved: \(goal.title)! 🏆"
            )
            context.insert(event)
            ChronicleAnimations.notification(.success)
        }

        try context.save()
        load(context: context)

        if milestone.isCompleted {
            if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
                XPService.shared.award(.milestoneCompleted, to: profile, context: context)
                if justCompleted {
                    XPService.shared.award(.goalCompleted, to: profile, context: context)
                    XPService.shared.checkGoalsAchievements(completedCount: completedGoals.count, profile: profile, context: context)
                }
            }
            DailyQuestService.shared.trackProgress(type: "check_goals", context: context)
        }
    }

    // MARK: - Delete
    func delete(_ goal: Goal, context: ModelContext) throws {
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
