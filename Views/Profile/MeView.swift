import SwiftUI
import SwiftData

struct MeView: View {
    @Query private var profiles: [UserProfile]
    @Query(filter: #Predicate<Book> { $0.status == "read" })
    private var finishedBooks: [Book]
    @Query(filter: #Predicate<MediaItem> { $0.status == "completed" })
    private var completedMedia: [MediaItem]
    @Query private var habits: [Habit]
    @Query(sort: \JournalEntry.date, order: .reverse) private var journalEntries: [JournalEntry]
    @Query(filter: #Predicate<Goal> { $0.status == "completed" }) private var completedGoals: [Goal]
    @Query(filter: #Predicate<FocusSession> { $0.wasCompleted }) private var focusSessions: [FocusSession]
    @Query private var unlockedAchievements: [Achievement]

    @Environment(AppState.self) private var appState
    @State private var showSettings   = false
    @State private var showEditProfile = false
    @State private var showWrapped = false

    private var profile: UserProfile? { profiles.first }

    private var bestHabitStreak: Int { habits.map(\.streak).max() ?? 0 }
    private var totalFocusHours: Double {
        Double(focusSessions.reduce(0) { $0 + $1.actualDuration }) / 3600
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {
                    profileHeader
                    statsGrid
                    moduleSummaryCards
                    Spacer(minLength: 90)
                }
                .padding(.top, ChronicleSpacing.m)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Me")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16, weight: .medium))
                    }
                }
            }
            .fullScreenCover(isPresented: $showWrapped) { LifeWrappedView() }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(ChronicleSpacing.largeRadius)
            }
            .sheet(isPresented: $showEditProfile) {
                if let p = profile {
                    ProfileEditView(profile: p)
                        .presentationDragIndicator(.visible)
                        .presentationCornerRadius(ChronicleSpacing.largeRadius)
                }
            }
        }
    }

    // MARK: - Profile header
    private var profileHeader: some View {
        VStack(spacing: ChronicleSpacing.l) {
            // Avatar + edit overlay
            ZStack(alignment: .bottomTrailing) {
                AvatarView(
                    name: profile?.displayName ?? "Chronicle",
                    imageData: profile?.avatarData,
                    size: 88
                )

                Button { showEditProfile = true } label: {
                    ZStack {
                        Circle()
                            .fill(appState.accentColor)
                            .frame(width: 26, height: 26)
                        Image(systemName: "pencil")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .offset(x: 2, y: 2)
            }

            VStack(spacing: ChronicleSpacing.xs) {
                Text(profile?.displayName ?? "Your Name")
                    .font(.system(size: 22, weight: .bold, design: .rounded))

                if Features.accounts, let username = profile?.username {
                    Text("@\(username)")
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.secondary)
                }

                if let bio = profile?.bio, !bio.isEmpty {
                    Text(bio)
                        .font(ChronicleTypography.footnote)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .padding(.top, ChronicleSpacing.xs)
                }
            }

            // Level badge
            if let p = profile {
                HStack(spacing: ChronicleSpacing.s) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(appState.accentColor)

                    Text("Level \(p.level)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(appState.accentColor)

                    Text("·")
                        .foregroundStyle(.tertiary)

                    Text("\(p.xp) XP")
                        .font(.system(size: 13, weight: .medium).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, ChronicleSpacing.l)
                .padding(.vertical, ChronicleSpacing.s)
                .background(appState.accentColor.opacity(0.08), in: Capsule())

                // XP Progress bar
                VStack(alignment: .leading, spacing: ChronicleSpacing.xs) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(appState.accentColor.opacity(0.1))
                            Capsule()
                                .fill(appState.accentColor)
                                .frame(width: geo.size.width * p.levelProgress)
                        }
                    }
                    .frame(height: 6)
                    .padding(.horizontal, ChronicleSpacing.xl4)

                    Text("\(p.xpToNextLevel) XP to level \(p.level + 1)")
                        .font(.system(size: 11, weight: .regular).monospacedDigit())
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    // MARK: - Stats grid
    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: ChronicleSpacing.m) {
            StatCard(icon: "book.fill",     color: ChronicleColors.books,         label: "Books",   value: "\(finishedBooks.count)")
            StatCard(icon: "film.fill",     color: ChronicleColors.entertainment, label: "Watched", value: "\(completedMedia.count)")
            StatCard(icon: "flame.fill",    color: ChronicleColors.habits,        label: "Streak",  value: bestHabitStreak > 0 ? "\(bestHabitStreak)d" : "–")
            StatCard(icon: "pencil",        color: ChronicleColors.journal,       label: "Entries", value: "\(journalEntries.count)")
            StatCard(icon: "target",        color: ChronicleColors.goals,         label: "Goals",   value: "\(completedGoals.count)")
            StatCard(icon: "timer",         color: ChronicleColors.focus,         label: "Hours",   value: totalFocusHours >= 1 ? String(format: "%.0f", totalFocusHours) : String(format: "%.1f", totalFocusHours))
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    // MARK: - Module summary cards
    private var moduleSummaryCards: some View {
        VStack(spacing: ChronicleSpacing.m) {
            NavigationLink {
                AchievementsView()
            } label: {
                ChronicleCard(moduleColor: appState.accentColor) {
                    HStack {
                        Image(systemName: "rosette")
                            .font(.system(size: 20))
                            .foregroundStyle(appState.accentColor)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Achievements")
                                .font(.system(size: 15, weight: .semibold))
                            Text("\(unlockedAchievements.count) of \(AchievementDefinition.available.count) unlocked")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
            .buttonStyle(.plain)

            HStack(spacing: ChronicleSpacing.m) {
                NavigationLink {
                    InsightsView()
                } label: {
                    meQuickCard(icon: "sparkles", label: "Insights", color: .indigo)
                }
                .buttonStyle(.plain)

                NavigationLink {
                    AnalyticsDashboardView()
                } label: {
                    meQuickCard(icon: "chart.xyaxis.line", label: "Charts", color: appState.accentColor)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)

            Button {
                showWrapped = true
            } label: {
                ZStack {
                    LinearGradient(
                        colors: [appState.accentColor, appState.accentColor.opacity(0.6), ChronicleColors.social.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))

                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("✦ Life Wrapped")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.8))
                            Text("Your \(String(Calendar.current.component(.year, from: .now))) in review")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }

                        Spacer()

                        Image(systemName: "sparkles")
                            .font(.system(size: 28, weight: .light))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .padding(ChronicleSpacing.cardPadding)
                }
                .frame(height: 76)
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Quick card helper (used in moduleSummaryCards)
extension MeView {
    func meQuickCard(icon: String, label: String, color: Color) -> some View {
        HStack(spacing: ChronicleSpacing.s) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 14, weight: .semibold))
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.quaternary)
        }
        .padding(ChronicleSpacing.cardPadding)
        .frame(maxWidth: .infinity)
        .background(color.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}

// MARK: - Stat Card
private struct StatCard: View {
    let icon: String
    let color: Color
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: ChronicleSpacing.s) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(color)

            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())

            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}

// MARK: - Achievements
struct AchievementsView: View {
    @Query private var unlocked: [Achievement]

    private var unlockedIDs: Set<String> { Set(unlocked.map(\.achievementID)) }

    private var unlockedCount: Int { unlocked.count }
    private var totalXPEarned: Int {
        unlocked.compactMap { a in
            AchievementDefinition.all.first(where: { $0.id == a.achievementID })?.xpReward
        }.reduce(0, +)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: ChronicleSpacing.xl2) {
                // Header stats
                HStack(spacing: ChronicleSpacing.m) {
                    achievementStatPill(
                        label: "Unlocked",
                        value: "\(unlockedCount)/\(AchievementDefinition.available.count)",
                        color: .indigo
                    )
                    achievementStatPill(
                        label: "XP Earned",
                        value: "\(totalXPEarned)",
                        color: .orange
                    )
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.top, ChronicleSpacing.m)

                // Grid
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                    spacing: ChronicleSpacing.xl
                ) {
                    ForEach(AchievementDefinition.available) { def in
                        let isUnlocked = unlockedIDs.contains(def.id)
                        let unlockDate = unlocked.first(where: { $0.achievementID == def.id })?.unlockedAt

                        AchievementBadge(definition: def, isUnlocked: isUnlocked, unlockedAt: unlockDate)
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.bottom, 90)
            }
        }
        .navigationTitle("Achievements")
        .navigationBarTitleDisplayMode(.large)
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
    }

    private func achievementStatPill(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ChronicleSpacing.m)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}

// MARK: - Achievement Badge
private struct AchievementBadge: View {
    let definition: AchievementDefinition
    let isUnlocked: Bool
    let unlockedAt: Date?

    @State private var showDetail = false

    var body: some View {
        Button { showDetail = true } label: {
            VStack(spacing: ChronicleSpacing.s) {
                ZStack {
                    Circle()
                        .fill(isUnlocked
                              ? categoryColor(definition.category).opacity(0.15)
                              : Color(uiColor: .systemGray5))
                        .frame(width: 64, height: 64)

                    Image(systemName: definition.icon)
                        .font(.system(size: 26, weight: .medium))
                        .foregroundStyle(isUnlocked
                                         ? categoryColor(definition.category)
                                         : Color(uiColor: .systemGray3))

                    if isUnlocked {
                        Circle()
                            .strokeBorder(categoryColor(definition.category).opacity(0.4), lineWidth: 2)
                            .frame(width: 64, height: 64)
                    }
                }
                .shadow(color: isUnlocked ? categoryColor(definition.category).opacity(0.2) : .clear,
                        radius: 6, y: 3)

                Text(definition.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isUnlocked ? .primary : .secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text("+\(definition.xpReward) XP")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(isUnlocked ? AnyShapeStyle(Color.orange) : AnyShapeStyle(.tertiary))
            }
        }
        .buttonStyle(.plain)
        .opacity(isUnlocked ? 1 : 0.55)
        .popover(isPresented: $showDetail) {
            achievementPopover
                .presentationCompactAdaptation(.popover)
        }
    }

    private var achievementPopover: some View {
        VStack(spacing: ChronicleSpacing.m) {
            ZStack {
                Circle()
                    .fill(isUnlocked
                          ? categoryColor(definition.category).opacity(0.15)
                          : Color(uiColor: .systemGray5))
                    .frame(width: 72, height: 72)
                Image(systemName: definition.icon)
                    .font(.system(size: 30))
                    .foregroundStyle(isUnlocked
                                     ? categoryColor(definition.category)
                                     : Color(uiColor: .systemGray3))
            }

            Text(definition.title)
                .font(.system(size: 16, weight: .bold))

            Text(definition.description)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if isUnlocked, let date = unlockedAt {
                Text("Unlocked \(date.formatted(date: .abbreviated, time: .omitted))")
                    .font(.system(size: 12))
                    .foregroundStyle(.tertiary)
            } else {
                Text("Not yet unlocked")
                    .font(.system(size: 12))
                    .foregroundStyle(.tertiary)
            }

            Text("+\(definition.xpReward) XP")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.orange)
                .padding(.horizontal, ChronicleSpacing.l)
                .padding(.vertical, ChronicleSpacing.xs)
                .background(.orange.opacity(0.1), in: Capsule())
        }
        .padding(ChronicleSpacing.xl)
        .frame(width: 240)
    }

    private func categoryColor(_ category: AchievementDefinition.Category) -> Color {
        switch category {
        case .books:         return ChronicleColors.books
        case .entertainment: return ChronicleColors.entertainment
        case .journal:       return ChronicleColors.journal
        case .habits:        return ChronicleColors.habits
        case .goals:         return ChronicleColors.goals
        case .focus:         return ChronicleColors.focus
        case .social:        return ChronicleColors.social
        case .streak:        return .yellow
        case .level:         return .purple
        }
    }
}
