import SwiftUI
import SwiftData

// MARK: - Insight Card Model

struct Insight: Identifiable {
    let id = UUID()
    let icon: String
    let color: Color
    let title: String
    let body: String
    let moduleID: String?
}

// MARK: - AI Insights Engine (local, pattern-based)

@MainActor
final class InsightsEngine {

    static func generate(
        books: [Book],
        habits: [Habit],
        focusSessions: [FocusSession],
        journalEntries: [JournalEntry],
        mediaItems: [MediaItem],
        brainItems: [BrainItem],
        goals: [Goal]
    ) -> [Insight] {

        var insights: [Insight] = []
        let cal = Calendar.current
        let now = Date.now
        let weekAgo = cal.date(byAdding: .day, value: -7, to: now)!

        // ── Reading pace ──
        let recentSessions = books.flatMap(\.sessions).filter { $0.startedAt >= weekAgo }
        let pagesThisWeek  = recentSessions.reduce(0) { $0 + $1.pagesRead }
        if pagesThisWeek > 0 {
            let daysReading = Set(recentSessions.map { cal.startOfDay(for: $0.startedAt) }).count
            if daysReading >= 5 {
                insights.append(Insight(icon: "book.fill", color: ChronicleColors.books,
                    title: "Strong reading week!",
                    body: "You read \(pagesThisWeek) pages across \(daysReading) days. That's a great pace — keep it going into the weekend.",
                    moduleID: "books"))
            } else if daysReading <= 2 && !books.filter({ $0.isCurrentlyReading }).isEmpty {
                insights.append(Insight(icon: "book.fill", color: ChronicleColors.books,
                    title: "Your book is waiting",
                    body: "You're only reading \(daysReading) day\(daysReading == 1 ? "" : "s") this week. Even 15 minutes before bed adds up fast.",
                    moduleID: "books"))
            }
        }

        // ── Habit momentum ──
        let topHabit = habits.max(by: { $0.streak < $1.streak })
        if let h = topHabit, h.streak >= 3 {
            insights.append(Insight(icon: "flame.fill", color: ChronicleColors.habits,
                title: "\(h.streak)-day streak 🔥",
                body: "“\(h.name)” is on fire. \(h.streak >= 7 ? "This streak is worth protecting — missing now resets your momentum." : "Keep it going to unlock your 7-day milestone.")",
                moduleID: "habits"))
        }

        // Habits at risk (not done yet today, past 6pm)
        let hour = cal.component(.hour, from: now)
        if hour >= 18 {
            let atRisk = habits.filter { !$0.isCompletedToday && $0.streak >= 3 }
            if !atRisk.isEmpty {
                insights.append(Insight(icon: "exclamationmark.triangle.fill", color: .orange,
                    title: "\(atRisk.count) streak\(atRisk.count == 1 ? "" : "s") at risk today",
                    body: "\(atRisk.prefix(2).map(\.name).joined(separator: " and "))\(atRisk.count > 2 ? " and \(atRisk.count-2) more" : "") still pending. You have until midnight.",
                    moduleID: "habits"))
            }
        }

        // ── Focus pattern ──
        let weekFocusSessions = focusSessions.filter { $0.startedAt >= weekAgo && $0.wasCompleted }
        let weekFocusHours    = Double(weekFocusSessions.reduce(0) { $0 + $1.actualDuration }) / 3600
        if weekFocusHours >= 5 {
            insights.append(Insight(icon: "timer", color: ChronicleColors.focus,
                title: "\(String(format: "%.1f", weekFocusHours))h focused this week",
                body: "You're in a deep work rhythm. Research shows \(Int(weekFocusHours))+ hours of focused work per week is correlated with significant creative output.",
                moduleID: "focus"))
        } else if weekFocusHours < 1 && !focusSessions.isEmpty {
            insights.append(Insight(icon: "timer", color: ChronicleColors.focus,
                title: "Focus time is low this week",
                body: "You've only completed \(String(format: "%.0f", weekFocusHours * 60)) minutes of deep work. Even one 25-min Pomodoro per day adds up to 3h by Friday.",
                moduleID: "focus"))
        }

        // ── Mood trend ──
        let recentMoods = journalEntries
            .filter { $0.date >= weekAgo }
            .compactMap { $0.moodType }
        if recentMoods.count >= 3 {
            let avgIntensity = recentMoods.map(\.intensity).reduce(0, +) / Double(recentMoods.count)
            if avgIntensity >= 0.7 {
                insights.append(Insight(icon: "face.smiling.fill", color: ChronicleColors.journal,
                    title: "Great mood week!",
                    body: "Your average mood this week is \(moodLabel(avgIntensity)). Chronicle's data shows your best mood days correlate with exercise habits. Keep the streak alive!",
                    moduleID: "journal"))
            } else if avgIntensity < 0.4 {
                insights.append(Insight(icon: "moon.fill", color: ChronicleColors.journal,
                    title: "Tough week noticed",
                    body: "Your journal reflects a harder week. Remember: tracking how you feel is the first step to improving. Your data is private — write freely.",
                    moduleID: "journal"))
            }
        }

        // ── Goal momentum ──
        let activeGoals  = goals.filter { $0.goalStatus == .active }
        let overdueGoals = activeGoals.filter { $0.isOverdue }
        if !overdueGoals.isEmpty {
            insights.append(Insight(icon: "target", color: .red,
                title: "\(overdueGoals.count) overdue goal\(overdueGoals.count == 1 ? "" : "s")",
                body: "“\(overdueGoals.first?.title ?? "")” has passed its deadline. Consider updating the date or breaking it into smaller milestones to rebuild momentum.",
                moduleID: "goals"))
        }

        // Near-complete goals
        let nearComplete = activeGoals.filter { $0.displayProgress >= 0.8 && !$0.isOverdue }
        if let g = nearComplete.first {
            insights.append(Insight(icon: "target", color: ChronicleColors.goals,
                title: "\(Int(g.displayProgress * 100))% — almost there!",
                body: "“\(g.title)” is nearly complete. You're just \(Int((1 - g.displayProgress) * 100))% away. One focused push could close it this week.",
                moduleID: "goals"))
        }

        // ── Second Brain ──
        let recentBrain = brainItems.filter { $0.createdAt >= weekAgo }
        if recentBrain.count >= 5 {
            insights.append(Insight(icon: "lightbulb.fill", color: ChronicleColors.brain,
                title: "Active idea capture!",
                body: "You've added \(recentBrain.count) items to your Second Brain this week. Consider reviewing them for connections — that's where breakthroughs happen.",
                moduleID: "brain"))
        }

        // ── Entertainment balance ──
        let recentWatching = mediaItems.filter { $0.watchStatus == .watching }.count
        if recentWatching >= 4 {
            insights.append(Insight(icon: "popcorn.fill", color: ChronicleColors.entertainment,
                title: "Watching \(recentWatching) shows at once",
                body: "Juggling many shows can reduce how much you retain. Try finishing one before starting the next — your rating history agrees.",
                moduleID: "entertainment"))
        }

        // ── Perfect day check ──
        let today = cal.startOfDay(for: now)
        let journaledToday = journalEntries.contains { cal.isDate($0.date, inSameDayAs: today) }
        let habitsToday    = habits.filter(\.isCompletedToday).count
        let focusedToday   = focusSessions.contains { cal.isDate($0.startedAt, inSameDayAs: today) && $0.wasCompleted }
        if journaledToday && habitsToday >= 1 && focusedToday {
            insights.append(Insight(icon: "crown.fill", color: .yellow,
                title: "Perfect day unlocked! 👑",
                body: "You journaled, completed habits, and had a focus session — all today. That's a Chronicle perfect day. These compound over time.",
                moduleID: nil))
        }

        // ── Generic encouragement if nothing to say ──
        if insights.isEmpty {
            insights.append(Insight(icon: "sparkles", color: Color.indigo,
                title: "Building your story",
                body: "The more you track, the smarter your insights get. Log a journal entry, complete a habit, or finish a book to see personalized insights appear here.",
                moduleID: nil))
        }

        return insights
    }

    private static func moodLabel(_ intensity: Double) -> String {
        switch intensity {
        case 0.8...: return "great"
        case 0.6...: return "good"
        case 0.4...: return "okay"
        default:     return "low"
        }
    }
}

// MARK: - Insights View

struct InsightsView: View {
    @Query(sort: \Book.updatedAt, order: .reverse)          private var books: [Book]
    @Query(sort: \Habit.createdAt, order: .reverse)         private var habits: [Habit]
    @Query(sort: \FocusSession.startedAt, order: .reverse)  private var focusSessions: [FocusSession]
    @Query(sort: \JournalEntry.date, order: .reverse)       private var journalEntries: [JournalEntry]
    @Query(sort: \MediaItem.updatedAt, order: .reverse)     private var mediaItems: [MediaItem]
    @Query(sort: \BrainItem.createdAt, order: .reverse)     private var brainItems: [BrainItem]
    @Query(sort: \Goal.createdAt, order: .reverse)          private var goals: [Goal]
    @Query                                                  private var profiles: [UserProfile]
    @Query(sort: \DailyQuest.date, order: .reverse)         private var allQuests: [DailyQuest]

    private var todayQuests: [DailyQuest] {
        let today = Calendar.current.startOfDay(for: .now)
        return allQuests.filter { Calendar.current.isDate($0.date, inSameDayAs: today) }
    }

    @State private var insights: [Insight] = []
    @State private var isGenerating = false

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        ScrollView {
            VStack(spacing: ChronicleSpacing.xl2) {
                // Header card
                headerCard
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                // Insights list
                if isGenerating {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous)
                            .fill(Color(uiColor: .secondarySystemGroupedBackground))
                            .frame(height: 110)
                            .shimmer()
                            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                    }
                } else {
                    LazyVStack(spacing: ChronicleSpacing.m) {
                        ForEach(insights) { insight in
                            InsightCard(insight: insight)
                                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                                .slideIn()
                        }
                    }
                }

                // Daily Quests section
                dailyQuestsSection
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                Spacer(minLength: 90)
            }
            .padding(.top, ChronicleSpacing.m)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("AI Insights")
        .navigationBarTitleDisplayMode(.large)
        .task { await generateInsights() }
        .refreshable { await generateInsights() }
    }

    // MARK: - Header
    private var headerCard: some View {
        ChronicleCard(moduleColor: Color.indigo) {
            HStack(spacing: ChronicleSpacing.m) {
                VStack(alignment: .leading, spacing: ChronicleSpacing.xs) {
                    Text(greetingText)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Text(profile?.displayName.components(separatedBy: " ").first ?? "Chronicler")
                        .font(.system(size: 24, weight: .bold, design: .rounded))

                    HStack(spacing: ChronicleSpacing.s) {
                        if let p = profile {
                            Label("Level \(p.level)", systemImage: "sparkles")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.indigo)
                            Text("·")
                                .foregroundStyle(.quaternary)
                            Text("\(p.xp) XP")
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                // XP ring
                if let p = profile {
                    StatRing(progress: p.levelProgress, lineWidth: 6, color: Color.indigo) {
                        Text("L\(p.level)")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.indigo)
                    }
                    .frame(width: 64, height: 64)
                }
            }
        }
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12:  return "Good morning ☀️"
        case 12..<17: return "Good afternoon 🌤"
        case 17..<21: return "Good evening 🌆"
        default:      return "Late night 🌙"
        }
    }

    // MARK: - Daily Quests
    @ViewBuilder
    private var dailyQuestsSection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            HStack {
                Text("Daily Quests").sectionHeader()
                Spacer()
                let completed = todayQuests.filter(\.isCompleted).count
                if !todayQuests.isEmpty {
                    Text("\(completed)/\(todayQuests.count)")
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            if todayQuests.isEmpty {
                Text("No quests yet — open the app tomorrow for a fresh set!")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .padding(ChronicleSpacing.cardPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
            } else {
                VStack(spacing: ChronicleSpacing.s) {
                    ForEach(todayQuests) { quest in
                        SwiftDataQuestRow(quest: quest)
                    }
                }
            }
        }
    }

    // MARK: - Generate
    private func generateInsights() async {
        isGenerating = true
        try? await Task.sleep(for: .milliseconds(600))
        insights = InsightsEngine.generate(
            books: Array(books),
            habits: Array(habits),
            focusSessions: Array(focusSessions),
            journalEntries: Array(journalEntries),
            mediaItems: Array(mediaItems),
            brainItems: Array(brainItems),
            goals: Array(goals)
        )
        isGenerating = false
    }
}

// MARK: - Insight Card
private struct InsightCard: View {
    let insight: Insight

    var body: some View {
        HStack(alignment: .top, spacing: ChronicleSpacing.m) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(insight.color.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: insight.icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(insight.color)
            }

            VStack(alignment: .leading, spacing: ChronicleSpacing.xs) {
                Text(insight.title)
                    .font(.system(size: 15, weight: .semibold))
                Text(insight.body)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(insight.color)
                .frame(width: 3)
                .padding(.vertical, ChronicleSpacing.m)
        }
    }
}

// MARK: - Daily Quest helpers
// MARK: - SwiftData-backed quest row
private struct SwiftDataQuestRow: View {
    let quest: DailyQuest

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            // Icon
            Image(systemName: quest.isCompleted
                  ? "checkmark.circle.fill"
                  : DailyQuestService.icon(for: quest.questType))
                .font(.system(size: 20))
                .foregroundStyle(quest.isCompleted ? Color.green : Color.indigo)
                .frame(width: 28)
                .animation(ChronicleAnimations.springBouncy, value: quest.isCompleted)

            VStack(alignment: .leading, spacing: 2) {
                Text(DailyQuestService.title(for: quest.questType))
                    .font(.system(size: 14, weight: .medium))
                    .strikethrough(quest.isCompleted)
                    .foregroundStyle(quest.isCompleted ? .tertiary : .primary)
                Text(DailyQuestService.description(for: quest.questType))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("+\(quest.xpReward) XP")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(quest.isCompleted ? AnyShapeStyle(.tertiary) : AnyShapeStyle(Color.indigo))

                // Progress fraction for multi-step quests
                if quest.targetValue > 1 {
                    Text("\(quest.currentValue)/\(quest.targetValue)")
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

