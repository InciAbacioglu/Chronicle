import SwiftUI
import SwiftData
import Charts

// MARK: - Life Wrapped
/// Spotify Wrapped–style annual review of the user's Chronicle data.
/// Shown as a full-screen paged card deck the user swipes through.
struct LifeWrappedView: View {
    @Query private var books: [Book]
    @Query private var mediaItems: [MediaItem]
    @Query private var journalEntries: [JournalEntry]
    @Query private var habits: [Habit]
    @Query private var goals: [Goal]
    @Query private var focusSessions: [FocusSession]
    @Query private var profiles: [UserProfile]

    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @State private var currentPage = 0
    @State private var appeared = false

    private var year: Int { Calendar.current.component(.year, from: .now) }
    private var profile: UserProfile? { profiles.first }

    // MARK: - Filtered to this year
    private var yearBooks: [Book] {
        books.filter { b in
            guard let d = b.finishedAt else { return false }
            return Calendar.current.component(.year, from: d) == year
        }
        .sorted { ($0.finishedAt ?? .distantPast) < ($1.finishedAt ?? .distantPast) }
    }
    private var yearMedia: [MediaItem] {
        mediaItems.filter { m in
            guard let d = m.completedAt else { return false }
            return Calendar.current.component(.year, from: d) == year
        }
    }
    private var yearJournal: [JournalEntry] {
        journalEntries.filter { Calendar.current.component(.year, from: $0.date) == year }
    }
    private var yearFocus: [FocusSession] {
        focusSessions.filter { Calendar.current.component(.year, from: $0.startedAt) == year }
    }
    private var yearCompletedGoals: [Goal] {
        goals.filter {
            guard $0.goalStatus == .completed, let d = $0.completedAt else { return false }
            return Calendar.current.component(.year, from: d) == year
        }
        .sorted { ($0.completedAt ?? .distantPast) < ($1.completedAt ?? .distantPast) }
    }

    // MARK: - Derived stats
    private var totalFocusHours: Double {
        Double(yearFocus.filter(\.wasCompleted).reduce(0) { $0 + $1.actualDuration }) / 3600
    }
    private var bestHabitStreak: Int { habits.filter { $0.habitFrequency != .weekly }.map(\.longestStreak).max() ?? 0 }
    private var totalPages: Int { yearBooks.reduce(0) { $0 + ($1.pageCount ?? 0) } }
    private var journaledDays: Int {
        Set(yearJournal.map { Calendar.current.startOfDay(for: $0.date) }).count
    }
    private var favoriteGenre: String? {
        yearBooks
            .flatMap(\.genres)
            .filter { !$0.isEmpty }
            .groupedCounts
            .max(by: { $0.value < $1.value })?.key
    }
    private var topMood: String? {
        yearJournal
            .compactMap(\.mood)
            .filter { !$0.isEmpty }
            .groupedCounts
            .max(by: { $0.value < $1.value })?.key
    }
    private var totalXP: Int { profile?.xp ?? 0 }
    private var currentLevel: Int { profile?.level ?? 1 }

    // MARK: - Pages
    private var pages: [WrappedPage] {
        [
            .intro,
            .books,
            .entertainment,
            .journal,
            .habits,
            .goals,
            .focus,
            .level,
            .outro
        ]
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            // Page content
            TabView(selection: $currentPage) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                    wrappedCard(for: page)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
            .animation(ChronicleAnimations.easeStandard, value: currentPage)

            // Close button
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(10)
                    .background(.black.opacity(0.3), in: Circle())
            }
            .padding(.top, 58)
            .padding(.trailing, ChronicleSpacing.l)

            // Page dots
            VStack {
                Spacer()
                pageIndicator
                    .padding(.bottom, 52)
            }
            .frame(maxWidth: .infinity)
            .allowsHitTesting(false)
        }
        .statusBarHidden()
        .onAppear {
            withAnimation(.easeIn(duration: 0.5)) { appeared = true }
        }
    }

    // MARK: - Page indicator
    private var pageIndicator: some View {
        HStack(spacing: 5) {
            ForEach(0..<pages.count, id: \.self) { i in
                Capsule()
                    .fill(.white.opacity(i == currentPage ? 1 : 0.35))
                    .frame(width: i == currentPage ? 20 : 6, height: 6)
                    .animation(ChronicleAnimations.spring, value: currentPage)
            }
        }
    }

    // MARK: - Card router
    @ViewBuilder
    private func wrappedCard(for page: WrappedPage) -> some View {
        switch page {
        case .intro:         introCard
        case .books:         booksCard
        case .entertainment: entertainmentCard
        case .journal:       journalCard
        case .habits:        habitsCard
        case .goals:         goalsCard
        case .focus:         focusCard
        case .level:         levelCard
        case .outro:         outroCard
        }
    }

    // MARK: - Intro card
    private var introCard: some View {
        WrappedBackground(colors: [.indigo, .purple, .pink]) {
            VStack(spacing: ChronicleSpacing.xl2) {
                Spacer()

                VStack(spacing: ChronicleSpacing.l) {
                    Text("✦")
                        .font(.system(size: 60))
                        .foregroundStyle(.white)
                    Text(String(year))
                        .font(.system(size: 80, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Your Life, Wrapped")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("A year of books, stories,\nhabits, and growth.")
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }

                Spacer()

                Text("Swipe to explore →")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.bottom, 80)
            }
        }
    }

    // MARK: - Books card
    private var booksCard: some View {
        WrappedBackground(colors: [Color(hex: "F59E0B"), Color(hex: "D97706"), Color(hex: "92400E")]) {
            VStack(alignment: .leading, spacing: 0) {
                Spacer()

                VStack(alignment: .leading, spacing: ChronicleSpacing.xl) {
                    wrappedLabel("Books")

                    BigNumber(value: "\(yearBooks.count)", label: "books finished")

                    wrappedDivider

                    if totalPages > 0 {
                        wrappedStat(value: "\(totalPages.formatted())", label: "pages turned")
                    }

                    if let genre = favoriteGenre {
                        wrappedStat(value: genre, label: "favorite genre")
                    }

                    if let top = yearBooks.first {
                        wrappedStat(value: top.title, label: "first book of the year")
                    }
                }
                .padding(.horizontal, ChronicleSpacing.xl2)

                Spacer()
            }
        }
    }

    // MARK: - Entertainment card
    private var entertainmentCard: some View {
        let movies = yearMedia.filter { $0.type == MediaType.movie.rawValue }
        let shows  = yearMedia.filter { $0.type == MediaType.tvShow.rawValue || $0.type == MediaType.anime.rawValue }
        let totalEpisodes = yearMedia.reduce(0) { $0 + $1.episodesWatched }

        return WrappedBackground(colors: [Color(hex: "3B82F6"), Color(hex: "1D4ED8"), Color(hex: "1E1B4B")]) {
            VStack(alignment: .leading, spacing: 0) {
                Spacer()

                VStack(alignment: .leading, spacing: ChronicleSpacing.xl) {
                    wrappedLabel("Entertainment")

                    BigNumber(value: "\(yearMedia.count)", label: "titles completed")

                    wrappedDivider

                    wrappedStat(value: "\(movies.count)", label: "movies watched")
                    wrappedStat(value: "\(shows.count)", label: "shows & anime")
                    if totalEpisodes > 0 {
                        wrappedStat(value: "\(totalEpisodes)", label: "episodes logged")
                    }
                }
                .padding(.horizontal, ChronicleSpacing.xl2)

                Spacer()
            }
        }
    }

    // MARK: - Journal card
    private var journalCard: some View {
        let moods = yearJournal.compactMap(\.mood).filter { !$0.isEmpty }
        let topMoodStr = moods.groupedCounts.max(by: { $0.value < $1.value })?.key ?? "—"

        return WrappedBackground(colors: [Color(hex: "10B981"), Color(hex: "047857"), Color(hex: "064E3B")]) {
            VStack(alignment: .leading, spacing: 0) {
                Spacer()

                VStack(alignment: .leading, spacing: ChronicleSpacing.xl) {
                    wrappedLabel("Journal")

                    BigNumber(value: "\(yearJournal.count)", label: "entries written")

                    wrappedDivider

                    wrappedStat(value: "\(journaledDays)", label: "days you journaled")
                    wrappedStat(value: topMoodStr.capitalized, label: "most frequent mood")

                    // Tiny mood chart
                    if moodMonthlyData().count >= 3 {
                        moodChart
                            .frame(height: 60)
                            .padding(.top, ChronicleSpacing.s)
                    }
                }
                .padding(.horizontal, ChronicleSpacing.xl2)

                Spacer()
            }
        }
    }

    // MARK: - Habits card
    private var habitsCard: some View {
        let topHabit = habits.max(by: { $0.totalCompletions < $1.totalCompletions })
        let totalCompletions = habits.reduce(0) { $0 + $1.totalCompletions }

        return WrappedBackground(colors: [Color(hex: "8B5CF6"), Color(hex: "6D28D9"), Color(hex: "3B0764")]) {
            VStack(alignment: .leading, spacing: 0) {
                Spacer()

                VStack(alignment: .leading, spacing: ChronicleSpacing.xl) {
                    wrappedLabel("Habits")

                    BigNumber(value: "\(bestHabitStreak)", label: "day longest streak")

                    wrappedDivider

                    wrappedStat(value: "\(totalCompletions)", label: "total completions")
                    if let h = topHabit {
                        wrappedStat(value: h.name, label: "most consistent habit")
                    }
                    wrappedStat(value: "\(habits.filter { !$0.isArchived }.count)", label: "active habits")
                }
                .padding(.horizontal, ChronicleSpacing.xl2)

                Spacer()
            }
        }
    }

    // MARK: - Goals card
    private var goalsCard: some View {
        WrappedBackground(colors: [Color(hex: "EF4444"), Color(hex: "B91C1C"), Color(hex: "450A0A")]) {
            VStack(alignment: .leading, spacing: 0) {
                Spacer()

                VStack(alignment: .leading, spacing: ChronicleSpacing.xl) {
                    wrappedLabel("Goals")

                    BigNumber(value: "\(yearCompletedGoals.count)", label: "goals achieved")

                    wrappedDivider

                    if let g = yearCompletedGoals.first {
                        wrappedStat(value: g.title, label: "first completed goal")
                    }
                    wrappedStat(value: "\(goals.count)", label: "total goals tracked")
                }
                .padding(.horizontal, ChronicleSpacing.xl2)

                Spacer()
            }
        }
    }

    // MARK: - Focus card
    private var focusCard: some View {
        let completedSessions = yearFocus.filter(\.wasCompleted).count
        let avgMinutes = completedSessions > 0
            ? yearFocus.filter(\.wasCompleted).map(\.actualDuration).reduce(0, +) / completedSessions / 60
            : 0

        return WrappedBackground(colors: [Color(hex: "F97316"), Color(hex: "C2410C"), Color(hex: "431407")]) {
            VStack(alignment: .leading, spacing: 0) {
                Spacer()

                VStack(alignment: .leading, spacing: ChronicleSpacing.xl) {
                    wrappedLabel("Focus")

                    BigNumber(
                        value: String(format: "%.0f", totalFocusHours),
                        label: "hours in deep work"
                    )

                    wrappedDivider

                    wrappedStat(value: "\(completedSessions)", label: "sessions completed")
                    if avgMinutes > 0 {
                        wrappedStat(value: "\(avgMinutes) min", label: "avg session length")
                    }
                }
                .padding(.horizontal, ChronicleSpacing.xl2)

                Spacer()
            }
        }
    }

    // MARK: - Level card
    private var levelCard: some View {
        WrappedBackground(colors: [.indigo, Color(hex: "7C3AED"), .purple]) {
            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: ChronicleSpacing.xl) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 52, weight: .light))
                        .foregroundStyle(.white)

                    VStack(spacing: ChronicleSpacing.s) {
                        Text("You reached")
                            .font(.system(size: 18))
                            .foregroundStyle(.white.opacity(0.75))

                        Text("Level \(currentLevel)")
                            .font(.system(size: 64, weight: .black, design: .rounded))
                            .foregroundStyle(.white)

                        Text("\(totalXP.formatted()) total XP earned")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.white.opacity(0.8))
                    }

                    VStack(spacing: ChronicleSpacing.m) {
                        wrappedXPRow(icon: "book.fill",  label: "From reading",    count: max(0, yearBooks.count * 50))
                        wrappedXPRow(icon: "flame.fill", label: "From habits",     count: max(0, habits.reduce(0) { $0 + $1.totalCompletions } * 10))
                        wrappedXPRow(icon: "pencil",     label: "From journaling", count: max(0, yearJournal.count * 15))
                        wrappedXPRow(icon: "target",     label: "From goals",      count: max(0, yearCompletedGoals.count * 100))
                    }
                    .padding(ChronicleSpacing.l)
                    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .padding(.horizontal, ChronicleSpacing.xl2)
                }

                Spacer()
            }
        }
    }

    // MARK: - Outro card
    private var outroCard: some View {
        WrappedBackground(colors: [.black, Color(hex: "0F0F23"), Color(hex: "1A0533")]) {
            VStack(spacing: ChronicleSpacing.xl2) {
                Spacer()

                VStack(spacing: ChronicleSpacing.l) {
                    Text("✦")
                        .font(.system(size: 48))
                        .foregroundStyle(.white)

                    Text("Another year,\nanother chapter.")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text("Keep building the life\nyou want to live.")
                        .font(.system(size: 18))
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.center)

                    Text("Chronicle · \(String(year))")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.35))
                        .padding(.top, ChronicleSpacing.m)
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Text("Done")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, ChronicleSpacing.l)
                        .background(.white, in: Capsule())
                }
                .padding(.horizontal, ChronicleSpacing.xl2)
                .padding(.bottom, 60)
            }
        }
    }

    // MARK: - Mood chart
    private var moodChart: some View {
        let data = moodMonthlyData()
        return Chart(data, id: \.month) { item in
            LineMark(
                x: .value("Month", item.month),
                y: .value("Mood", item.avgIntensity)
            )
            .foregroundStyle(.white.opacity(0.8))
            .interpolationMethod(.catmullRom)

            AreaMark(
                x: .value("Month", item.month),
                y: .value("Mood", item.avgIntensity)
            )
            .foregroundStyle(.white.opacity(0.15))
            .interpolationMethod(.catmullRom)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 1...5)
    }

    private func moodMonthlyData() -> [MoodPoint] {
        let grouped = Dictionary(grouping: yearJournal) { entry -> Int in
            Calendar.current.component(.month, from: entry.date)
        }
        return (1...12).compactMap { month in
            guard let entries = grouped[month], !entries.isEmpty else { return nil }
            let intensities = entries.compactMap(\.moodIntensity)
            guard !intensities.isEmpty else { return nil }
            // moodIntensity is 0.0–1.0; scale to 1–5 for chart
            let avgRaw = intensities.reduce(0, +) / Double(intensities.count)
            let scaled = max(1.0, avgRaw * 5.0)
            return MoodPoint(month: month, avgIntensity: scaled)
        }
    }

    // MARK: - Helper views
    private func wrappedLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 13, weight: .semibold, design: .monospaced))
            .foregroundStyle(.white.opacity(0.6))
            .tracking(2)
    }

    private var wrappedDivider: some View {
        Rectangle()
            .fill(.white.opacity(0.2))
            .frame(height: 1)
    }

    private func wrappedStat(value: String, label: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: ChronicleSpacing.s) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.65))
        }
    }

    private func wrappedXPRow(icon: String, label: String, count: Int) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.8))
                .frame(width: 20)
            Text(label)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.75))
            Spacer()
            Text("+\(count) XP")
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .foregroundStyle(.white.opacity(0.9))
        }
    }
}

// MARK: - Supporting types
private enum WrappedPage {
    case intro, books, entertainment, journal, habits, goals, focus, level, outro
}

private struct MoodPoint {
    let month: Int
    let avgIntensity: Double
}

// MARK: - Gradient background wrapper
private struct WrappedBackground<Content: View>: View {
    let colors: [Color]
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            LinearGradient(
                colors: colors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            content()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Big number display
private struct BigNumber: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(size: 72, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text(label)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))
        }
    }
}

// MARK: - Array groupedCounts helper
private extension Array where Element == String {
    var groupedCounts: [String: Int] {
        reduce(into: [:]) { $0[$1, default: 0] += 1 }
    }
}
