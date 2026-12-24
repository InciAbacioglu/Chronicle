import Foundation
import SwiftData

@Model
final class Goal {
    @Attribute(.unique) var id: UUID
    var title: String
    var desc: String?
    var category: String
    var icon: String
    var colorHex: String
    var deadline: Date?
    var progressValue: Double              // 0.0–1.0
    var status: String                     // GoalStatus.rawValue
    var isPrivate: Bool
    @Attribute(.externalStorage) var coverImageData: Data?
    var createdAt: Date
    var updatedAt: Date
    var completedAt: Date?

    @Relationship(deleteRule: .cascade) var milestones: [Milestone]

    init(
        title: String,
        category: String = "Personal",
        icon: String = "target",
        colorHex: String = "EF4444"
    ) {
        self.id            = UUID()
        self.title         = title
        self.category      = category
        self.icon          = icon
        self.colorHex      = colorHex
        self.progressValue = 0
        self.status        = GoalStatus.active.rawValue
        self.isPrivate     = false
        self.createdAt     = .now
        self.updatedAt     = .now
        self.milestones    = []
    }

    var goalStatus: GoalStatus {
        get { GoalStatus(rawValue: status) ?? .active }
        set { status = newValue.rawValue; updatedAt = .now }
    }

    var completedMilestones: Int {
        milestones.filter(\.isCompleted).count
    }

    var milestoneFraction: Double {
        guard !milestones.isEmpty else { return progressValue }
        return Double(completedMilestones) / Double(milestones.count)
    }

    var displayProgress: Double {
        milestones.isEmpty ? progressValue : milestoneFraction
    }

    var daysRemaining: Int? {
        guard let deadline else { return nil }
        return Calendar.current.dateComponents([.day], from: Date.now.startOfDay, to: deadline.startOfDay).day
    }

    var isOverdue: Bool {
        guard let days = daysRemaining else { return false }
        return days < 0 && goalStatus == .active
    }
}

@Model
final class Milestone {
    @Attribute(.unique) var id: UUID
    var goalID: UUID
    var title: String
    var isCompleted: Bool
    var dueDate: Date?
    var completedAt: Date?
    var notes: String?
    var order: Int

    init(goalID: UUID, title: String, order: Int = 0) {
        self.id          = UUID()
        self.goalID      = goalID
        self.title       = title
        self.isCompleted = false
        self.order       = order
    }

    func complete() {
        isCompleted = true
        completedAt = .now
    }
}
