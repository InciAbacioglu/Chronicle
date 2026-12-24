import Foundation
import SwiftData

@Model
final class UserProfile {
    @Attribute(.unique) var id: UUID
    var username: String
    var displayName: String
    var bio: String
    @Attribute(.externalStorage) var avatarData: Data?
    var interests: [String]
    var xp: Int
    var level: Int
    var streakDays: Int
    var longestStreak: Int
    var createdAt: Date
    var theme: String
    var accentColorID: String
    var lastActiveDate: Date?
    var yearReadingGoal: Int            // books per year target
    var lastQuestDate: Date?            // tracks when daily quests were last generated

    init(
        username: String,
        displayName: String,
        bio: String = "",
        interests: [String] = [],
        accentColorID: String = "chronicle"
    ) {
        self.id               = UUID()
        self.username         = username
        self.displayName      = displayName
        self.bio              = bio
        self.interests        = interests
        self.xp               = 0
        self.level            = 1
        self.streakDays       = 0
        self.longestStreak    = 0
        self.createdAt        = .now
        self.theme            = "system"
        self.accentColorID    = accentColorID
        self.yearReadingGoal  = 24
        self.lastQuestDate    = nil
    }

    var levelProgress: Double {
        let xpForCurrentLevel = xpRequired(for: level)
        let xpForNextLevel    = xpRequired(for: level + 1)
        let earned            = xp - xpForCurrentLevel
        let needed            = xpForNextLevel - xpForCurrentLevel
        guard needed > 0 else { return 1 }
        return Double(earned) / Double(needed)
    }

    var xpToNextLevel: Int {
        xpRequired(for: level + 1) - xp
    }

    private func xpRequired(for level: Int) -> Int {
        // Each level requires 20% more XP: L1=0, L2=100, L3=220, ...
        guard level > 1 else { return 0 }
        var total = 0
        var base  = 100
        for _ in 1..<level {
            total += base
            base = Int(Double(base) * 1.2)
        }
        return total
    }
}
