import SwiftUI
import SwiftData

// MARK: - Daily Quest Service
/// Generates and refreshes daily quests in SwiftData.
/// Call `refreshIfNeeded(context:)` on app launch and when returning to foreground.
@MainActor
final class DailyQuestService {

    static let shared = DailyQuestService()
    private init() {}

    // MARK: - Quest definitions
    private struct QuestDefinition {
        let type: String
        let icon: String
        let title: String
        let description: String
        let targetValue: Int
        let xpReward: Int
    }

    private static let pool: [QuestDefinition] = [
        QuestDefinition(type: "read_pages",       icon: "book.fill",         title: "Page Turner",
                        description: "Read 20 pages today",       targetValue: 20,  xpReward: 30),
        QuestDefinition(type: "log_habit",         icon: "flame.fill",        title: "On Fire",
                        description: "Complete 2 habits today",   targetValue: 2,   xpReward: 25),
        QuestDefinition(type: "journal_entry",     icon: "pencil.and.outline",title: "Inner Voice",
                        description: "Write a journal entry",     targetValue: 1,   xpReward: 20),
        QuestDefinition(type: "focus_session",     icon: "timer",             title: "Deep Work",
                        description: "Complete a focus session",  targetValue: 1,   xpReward: 35),
        QuestDefinition(type: "complete_habit",    icon: "checkmark.circle.fill", title: "Consistent",
                        description: "Complete 3 habits today",   targetValue: 3,   xpReward: 40),
        QuestDefinition(type: "log_media",         icon: "film.fill",         title: "Movie Night",
                        description: "Log an episode or movie",   targetValue: 1,   xpReward: 15),
        QuestDefinition(type: "brain_capture",     icon: "lightbulb.fill",    title: "Idea Capture",
                        description: "Save 2 ideas to Brain",     targetValue: 2,   xpReward: 20),
        QuestDefinition(type: "check_goals",       icon: "target",            title: "Goal Focused",
                        description: "Update a goal milestone",   targetValue: 1,   xpReward: 25),
        QuestDefinition(type: "long_focus",        icon: "hourglass.bottomhalf.filled", title: "Flow State",
                        description: "Focus for 50+ minutes",     targetValue: 1,   xpReward: 60),
        QuestDefinition(type: "five_habits",       icon: "bolt.fill",         title: "Power Day",
                        description: "Complete 5 habits today",   targetValue: 5,   xpReward: 75),
    ]

    // MARK: - Refresh
    /// Deletes stale quests and generates 3 new ones if it's a new day.
    func refreshIfNeeded(context: ModelContext) {
        guard let profile = fetchProfile(context: context) else { return }

        let today = Calendar.current.startOfDay(for: .now)

        // Already generated today?
        if let last = profile.lastQuestDate,
           Calendar.current.isDate(last, inSameDayAs: today) {
            return
        }

        // Delete yesterday's quests
        let old = (try? context.fetch(FetchDescriptor<DailyQuest>())) ?? []
        old.forEach { context.delete($0) }

        // Pick 3 random quests (no duplicates)
        let picked = Self.pool.shuffled().prefix(3)
        for def in picked {
            let quest = DailyQuest(
                date: today,
                questType: def.type,
                targetValue: def.targetValue,
                xpReward: def.xpReward
            )
            context.insert(quest)
        }

        profile.lastQuestDate = today
        try? context.save()
    }

    // MARK: - Progress updates
    /// Call this after the relevant user action to increment quest progress.
    func trackProgress(type: String, by amount: Int = 1, context: ModelContext) {
        let today = Calendar.current.startOfDay(for: .now)
        let quests = (try? context.fetch(FetchDescriptor<DailyQuest>(
            predicate: #Predicate { $0.questType == type && !$0.isCompleted }
        ))) ?? []

        for quest in quests where Calendar.current.isDate(quest.date, inSameDayAs: today) {
            update(quest, to: quest.currentValue + amount, context: context)
        }
        try? context.save()
    }

    /// For quests that follow a count which can also go down, such as habits done today.
    func setProgress(type: String, to value: Int, context: ModelContext) {
        let quests = (try? context.fetch(FetchDescriptor<DailyQuest>(
            predicate: #Predicate { $0.questType == type && !$0.isCompleted }
        ))) ?? []
        for quest in quests where quest.date.isToday {
            update(quest, to: value, context: context)
        }
        try? context.save()
    }

    private func update(_ quest: DailyQuest, to value: Int, context: ModelContext) {
        quest.currentValue = min(quest.targetValue, value)
        guard quest.currentValue >= quest.targetValue else { return }
        quest.isCompleted = true
        if let profile = fetchProfile(context: context) {
            XPService.shared.award(points: quest.xpReward, to: profile, context: context)
        }
        ChronicleHapticsEngine.shared.playQuestComplete()
    }

    // MARK: - Quest metadata (for display)
    static func icon(for type: String) -> String {
        pool.first(where: { $0.type == type })?.icon ?? "star.fill"
    }

    static func title(for type: String) -> String {
        pool.first(where: { $0.type == type })?.title ?? "Quest"
    }

    static func description(for type: String) -> String {
        pool.first(where: { $0.type == type })?.description ?? ""
    }

    // MARK: - Private helpers
    private func fetchProfile(context: ModelContext) -> UserProfile? {
        try? context.fetch(FetchDescriptor<UserProfile>()).first
    }
}
