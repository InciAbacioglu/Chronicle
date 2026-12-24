import Foundation
import SwiftData

@Model
final class Achievement {
    @Attribute(.unique) var id: UUID
    var achievementID: String              // static identifier e.g. "first_book"
    var unlockedAt: Date
    var progressValue: Double?             // for partial achievements

    init(achievementID: String, progress: Double? = nil) {
        self.id              = UUID()
        self.achievementID   = achievementID
        self.unlockedAt      = .now
        self.progressValue   = progress
    }
}

@Model
final class DailyQuest {
    @Attribute(.unique) var id: UUID
    var date: Date
    var questType: String
    var targetValue: Int
    var currentValue: Int
    var isCompleted: Bool
    var xpReward: Int

    init(date: Date = .now, questType: String, targetValue: Int, xpReward: Int) {
        self.id           = UUID()
        self.date         = date
        self.questType    = questType
        self.targetValue  = targetValue
        self.currentValue = 0
        self.isCompleted  = false
        self.xpReward     = xpReward
    }

    var progressFraction: Double {
        guard targetValue > 0 else { return 0 }
        return Double(min(currentValue, targetValue)) / Double(targetValue)
    }
}

// MARK: - Static achievement definitions
struct AchievementDefinition: Identifiable {
    let id: String
    let title: String
    let description: String
    let icon: String
    let xpReward: Int
    let category: Category

    enum Category: String {
        case books, entertainment, journal, habits, goals, focus, social, streak, level
    }

    /// Achievements people can actually earn in this build.
    static var available: [AchievementDefinition] { all.filter { Features.social || $0.category != .social } }

    static let all: [AchievementDefinition] = [
        .init(id: "first_book",       title: "First Chapter",   description: "Add your first book",        icon: "book.fill",         xpReward: 50,  category: .books),
        .init(id: "bookworm",         title: "Bookworm",        description: "Read 10 books",              icon: "books.vertical.fill", xpReward: 200, category: .books),
        .init(id: "cinephile",        title: "Cinephile",       description: "Watch 25 movies",            icon: "film.fill",           xpReward: 150, category: .entertainment),
        .init(id: "journal_7",        title: "7-Day Journalist",description: "Journal 7 days in a row",   icon: "pencil.and.outline",  xpReward: 100, category: .journal),
        .init(id: "habit_streak_7",   title: "Week Warrior",    description: "7-day habit streak",        icon: "flame.fill",          xpReward: 100, category: .habits),
        .init(id: "habit_streak_30",  title: "Iron Will",       description: "30-day habit streak",       icon: "bolt.fill",           xpReward: 500, category: .habits),
        .init(id: "first_goal",       title: "Goal Setter",     description: "Complete your first goal",  icon: "target",              xpReward: 75,  category: .goals),
        .init(id: "focus_10h",        title: "Flow State",      description: "10 hours of focus time",    icon: "timer",               xpReward: 200, category: .focus),
        .init(id: "social_1",         title: "Connected",       description: "Make your first friend",    icon: "person.2.fill",       xpReward: 50,  category: .social),
        .init(id: "streak_365",       title: "Year of Life",    description: "365-day app streak",        icon: "calendar.badge.clock",xpReward: 1000, category: .streak),
    ]
}
