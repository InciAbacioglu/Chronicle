import SwiftData
import SwiftUI

// MARK: - XP Award Amounts

enum XPAward {
    // Books
    case bookAdded
    case readingSession
    case bookFinished
    case bookRated

    // Entertainment
    case mediaAdded
    case episodeLogged
    case movieWatched
    case showCompleted

    // Journal
    case journalEntry

    // Habits
    case habitCompleted
    case habitStreak7
    case habitStreak30
    case habitStreak100

    // Goals
    case milestoneCompleted
    case goalCompleted

    // Focus (by duration)
    case focusSession25min
    case focusSession50min
    case focusSession90min

    // Second Brain
    case brainItemAdded

    // Social
    case friendAdded

    // Bonuses
    case firstEntryEver
    case perfectDay

    /// Several actions share the same amount, so this can't be an `Int` raw-value enum.
    var points: Int {
        switch self {
        case .bookAdded: return 10
        case .readingSession: return 5
        case .bookFinished: return 50
        case .bookRated: return 5
        case .mediaAdded: return 5
        case .episodeLogged: return 8
        case .movieWatched: return 20
        case .showCompleted: return 40
        case .journalEntry: return 15
        case .habitCompleted: return 10
        case .habitStreak7: return 30
        case .habitStreak30: return 150
        case .habitStreak100: return 500
        case .milestoneCompleted: return 20
        case .goalCompleted: return 100
        case .focusSession25min: return 20
        case .focusSession50min: return 45
        case .focusSession90min: return 80
        case .brainItemAdded: return 5
        case .friendAdded: return 10
        case .firstEntryEver: return 50
        case .perfectDay: return 75
        }
    }
}

// MARK: - XP Service

@MainActor
final class XPService {

    static let shared = XPService()
    static let lastPerfectDayKey = "chronicle.lastPerfectDay"
    private init() {}

    // MARK: - Award XP

    func award(_ amount: XPAward, to profile: UserProfile, context: ModelContext) {
        award(points: amount.points, to: profile, context: context)
    }

    // AppState reference to trigger level-up overlay
    weak var appState: AppState?

    func award(points: Int, to profile: UserProfile, context: ModelContext) {
        guard points > 0 else { return }
        let oldLevel = profile.level
        profile.xp += points

        // Recalculate level
        while profile.xp >= xpRequired(for: profile.level + 1) {
            profile.level += 1
        }

        if profile.level > oldLevel {
            handleLevelUp(from: oldLevel, to: profile.level, context: context)
        }

        try? context.save()
    }

    /// Takes back XP when the action that earned it is undone.
    func revoke(_ amount: XPAward, from profile: UserProfile, context: ModelContext) {
        profile.xp = max(0, profile.xp - amount.points)
        while profile.level > 1 && profile.xp < xpRequired(for: profile.level) {
            profile.level -= 1
        }
        try? context.save()
    }

    // MARK: - Days in a row

    /// Counts the days in a row the app was opened.
    func registerActiveDay(context: ModelContext, now: Date = .now) {
        guard let profile = context.userProfile else { return }
        let days = profile.lastActiveDate.map {
            Calendar.current.dateComponents([.day], from: $0.startOfDay, to: now.startOfDay).day ?? 0
        }
        if days == 0 { return }
        profile.streakDays = days == 1 ? profile.streakDays + 1 : 1
        profile.longestStreak = max(profile.longestStreak, profile.streakDays)
        profile.lastActiveDate = now
        if profile.streakDays >= 365 {
            unlockAchievementIfNeeded(id: "streak_365", profile: profile, context: context)
        }
    }

    // MARK: - Level Up Handler

    private func handleLevelUp(from old: Int, to new: Int, context: ModelContext) {
        // Premium CoreHaptics level-up pattern
        ChronicleHapticsEngine.shared.playLevelUp()

        let event = TimelineEvent(
            sourceModuleID: "chronicle",
            sourceEntityID: UUID(),
            eventType: .achievementEarned,
            title: "⬆️ Level \(new) reached!",
            subtitle: "Keep going — Chronicle Level \(new)"
        )
        context.insert(event)

        // Show celebration overlay
        appState?.triggerLevelUp(to: new)
    }

    // MARK: - XP Formula (mirrors UserProfile.xpRequired)
    func xpRequired(for level: Int) -> Int {
        guard level > 1 else { return 0 }
        var total = 0; var base = 100
        for _ in 1..<level { total += base; base = Int(Double(base) * 1.2) }
        return total
    }

    // MARK: - Achievement Unlock

    func unlockAchievementIfNeeded(id: String, profile: UserProfile, context: ModelContext) {
        guard let def = AchievementDefinition.all.first(where: { $0.id == id }) else { return }

        // Fetch existing achievements to avoid duplicates
        let descriptor = FetchDescriptor<Achievement>(
            predicate: #Predicate<Achievement> { $0.achievementID == id }
        )
        let existing = (try? context.fetch(descriptor)) ?? []
        guard existing.isEmpty else { return }

        // Unlock
        let achievement = Achievement(achievementID: id)
        context.insert(achievement)
        award(points: def.xpReward, to: profile, context: context)

        // Timeline event
        let event = TimelineEvent(
            sourceModuleID: "chronicle",
            sourceEntityID: achievement.id,
            eventType: .achievementEarned,
            title: "🏅 \(def.title)",
            subtitle: def.description
        )
        context.insert(event)
        try? context.save()
        // Premium haptic pattern for achievement unlock
        ChronicleHapticsEngine.shared.playAchievementUnlocked()
    }

    // MARK: - Batch achievement checks (call after key actions)

    func checkBooksAchievements(totalCount: Int, readCount: Int, profile: UserProfile, context: ModelContext) {
        if totalCount >= 1 { unlockAchievementIfNeeded(id: "first_book", profile: profile, context: context) }
        if readCount >= 10 { unlockAchievementIfNeeded(id: "bookworm",   profile: profile, context: context) }
    }

    func checkMediaAchievements(moviesWatched: Int, profile: UserProfile, context: ModelContext) {
        if moviesWatched >= 25 { unlockAchievementIfNeeded(id: "cinephile", profile: profile, context: context) }
    }

    func checkHabitsAchievements(maxStreak: Int, profile: UserProfile, context: ModelContext) {
        if maxStreak >= 7  { unlockAchievementIfNeeded(id: "habit_streak_7",  profile: profile, context: context) }
        if maxStreak >= 30 { unlockAchievementIfNeeded(id: "habit_streak_30", profile: profile, context: context) }
    }

    func checkFocusAchievements(totalHours: Double, profile: UserProfile, context: ModelContext) {
        if totalHours >= 10 { unlockAchievementIfNeeded(id: "focus_10h", profile: profile, context: context) }
    }

    func checkJournalAchievements(streak: Int, profile: UserProfile, context: ModelContext) {
        if streak >= 7 { unlockAchievementIfNeeded(id: "journal_7", profile: profile, context: context) }
    }

    func checkGoalsAchievements(completedCount: Int, profile: UserProfile, context: ModelContext) {
        if completedCount >= 1 { unlockAchievementIfNeeded(id: "first_goal", profile: profile, context: context) }
    }

    func checkSocialAchievements(friendCount: Int, profile: UserProfile, context: ModelContext) {
        if friendCount >= 1 { unlockAchievementIfNeeded(id: "social_1", profile: profile, context: context) }
    }

    // MARK: - Perfect Day
    /// Awards 75 XP once per day if user journaled, completed ≥1 habit, and had a focus session.
    func checkPerfectDay(context: ModelContext) {
        let cal   = Calendar.current
        let today = cal.startOfDay(for: .now)
        let key   = Self.lastPerfectDayKey

        // Already awarded today?
        if let last = UserDefaults.standard.object(forKey: key) as? Date,
           cal.isDate(last, inSameDayAs: today) { return }

        let journals     = (try? context.fetch(FetchDescriptor<JournalEntry>())) ?? []
        let habits       = (try? context.fetch(FetchDescriptor<Habit>())) ?? []
        let focusSess    = (try? context.fetch(FetchDescriptor<FocusSession>())) ?? []

        let journaledToday = journals.contains { cal.isDate($0.date, inSameDayAs: today) }
        let habitsToday    = habits.filter { $0.isCompleted(on: today) }.count >= 1
        let focusedToday   = focusSess.contains { cal.isDate($0.startedAt, inSameDayAs: today) && $0.wasCompleted }

        guard journaledToday && habitsToday && focusedToday else { return }

        UserDefaults.standard.set(today, forKey: key)
        if let profile = (try? context.fetch(FetchDescriptor<UserProfile>()))?.first {
            award(.perfectDay, to: profile, context: context)

            let event = TimelineEvent(
                sourceModuleID: "chronicle",
                sourceEntityID: UUID(),
                eventType: .achievementEarned,
                title: "👑 Perfect Day!",
                subtitle: "Journal + Habits + Focus all in one day"
            )
            context.insert(event)
            try? context.save()

            // Premium haptic for perfect day
            ChronicleHapticsEngine.shared.playStreakMilestone()
        }
    }
}

// MARK: - Convenience extensions on ViewModels
// Each ViewModel calls XPService.shared.award(...) after successful actions.
// The UserProfile is fetched from SwiftData context in each call site.
//
// Usage pattern:
//   if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
//       XPService.shared.award(.bookFinished, to: profile, context: context)
//       XPService.shared.checkBooksAchievements(readCount: vm.readCount, profile: profile, context: context)
//   }
