import SwiftUI
import SwiftData
import Charts

struct AnalyticsDashboardView: View {
    @Query(sort: \JournalEntry.date, order: .reverse) private var entries: [JournalEntry]
    @Query(sort: \Book.updatedAt, order: .reverse)    private var books: [Book]
    @Query(sort: \Habit.createdAt, order: .reverse)   private var habits: [Habit]
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var focusSessions: [FocusSession]
    @Query(sort: \MediaItem.updatedAt, order: .reverse)    private var mediaItems: [MediaItem]

    @State private var selectedPeriod: AnalyticsPeriod = .week

    enum AnalyticsPeriod: String, CaseIterable {
        case week = "7 Days", month = "30 Days", year = "Year"
        var days: Int {
            switch self { case .week: return 7; case .month: return 30; case .year: return 365 }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: ChronicleSpacing.xl2) {
                periodPicker
                    .padding(.top, ChronicleSpacing.m)

                // ── Mood Trend ──
                if !moodDataPoints.isEmpty {
                    ChartCard(title: "Mood Trend", icon: "face.smiling", color: ChronicleColors.journal) {
                        moodLineChart
                    }
                }

                // ── Reading Pages ──
                if !readingDataPoints.isEmpty {
                    ChartCard(title: "Pages Read", icon: "book.fill", color: ChronicleColors.books) {
                        readingBarChart
                    }
                }

                // ── Habit Completion ──
                if !habitCompletionData.isEmpty {
                    ChartCard(title: "Habit Completion Rate", icon: "flame.fill", color: ChronicleColors.habits) {
                        habitCompletionChart
                    }
                }

                // ── Focus Hours ──
                if !focusDataPoints.isEmpty {
                    ChartCard(title: "Focus Hours", icon: "timer", color: ChronicleColors.focus) {
                        focusBarChart
                    }
                }

                // ── Genre Breakdown ──
                if !genreBreakdown.isEmpty {
                    ChartCard(title: "Genre Breakdown", icon: "popcorn.fill", color: ChronicleColors.entertainment) {
                        genreDonutChart
                    }
                }

                summaryStatsGrid

                Spacer(minLength: 100)
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Charts")
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - Period picker
    private var periodPicker: some View {
        Picker("Period", selection: $selectedPeriod) {
            ForEach(AnalyticsPeriod.allCases, id: \.self) {
                Text($0.rawValue).tag($0)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Date helpers
    private var periodStart: Date {
        // Today counts as one of the days.
        Calendar.current.date(byAdding: .day, value: 1 - selectedPeriod.days, to: .now.startOfDay) ?? .now.startOfDay
    }

    private func daysInPeriod() -> [Date] {
        (0..<selectedPeriod.days).compactMap {
            Calendar.current.date(byAdding: .day, value: $0, to: periodStart)
        }
    }

    // ================================================================
    // MARK: - Mood Data
    // ================================================================

    private var moodDataPoints: [(date: Date, intensity: Double)] {
        // One point per day: the average when a day has several entries.
        var byDay: [Date: [Double]] = [:]
        for entry in entries where entry.date >= periodStart {
            guard let intensity = entry.moodIntensity ?? entry.moodType?.intensity else { continue }
            byDay[entry.date.startOfDay, default: []].append(intensity)
        }
        return byDay
            .map { ($0.key, $0.value.reduce(0, +) / Double($0.value.count)) }
            .sorted { $0.0 < $1.0 }
    }

    private var moodLineChart: some View {
        Chart {
            ForEach(moodDataPoints, id: \.date) { point in
                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Mood", point.intensity)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(ChronicleColors.journal)

                AreaMark(
                    x: .value("Date", point.date),
                    yStart: .value("Base", 0),
                    yEnd: .value("Mood", point.intensity)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [ChronicleColors.journal.opacity(0.3), ChronicleColors.journal.opacity(0)],
                        startPoint: .top, endPoint: .bottom
                    )
                )

                PointMark(
                    x: .value("Date", point.date),
                    y: .value("Mood", point.intensity)
                )
                .foregroundStyle(ChronicleColors.journal)
                .symbolSize(30)
            }
        }
        .chartYScale(domain: 0...1)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: max(1, selectedPeriod.days / 5))) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    .font(.system(size: 10))
            }
        }
        .chartYAxis {
            AxisMarks(values: [0.2, 0.5, 0.8]) { val in
                AxisValueLabel {
                    if let d = val.as(Double.self) {
                        Text(moodLabel(d)).font(.system(size: 10))
                    }
                }
                AxisGridLine()
            }
        }
        .frame(height: 160)
    }

    private func moodLabel(_ intensity: Double) -> String {
        switch intensity {
        case 0.8...: return "Great"
        case 0.6...: return "Good"
        case 0.4...: return "Okay"
        default:     return "Low"
        }
    }

    // ================================================================
    // MARK: - Reading Data
    // ================================================================

    struct DailyPages: Identifiable {
        let id = UUID()
        let date: Date
        let pages: Int
    }

    private var readingDataPoints: [DailyPages] {
        var map: [Date: Int] = [:]
        for book in books {
            for session in book.sessions where session.startedAt >= periodStart {
                let day = session.startedAt.startOfDay
                map[day, default: 0] += session.pagesRead
            }
        }
        return map.map { DailyPages(date: $0.key, pages: $0.value) }
            .sorted { $0.date < $1.date }
    }

    private var readingBarChart: some View {
        Chart(readingDataPoints) { point in
            BarMark(
                x: .value("Date", point.date, unit: .day),
                y: .value("Pages", point.pages)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [ChronicleColors.books, ChronicleColors.books.opacity(0.5)],
                    startPoint: .top, endPoint: .bottom
                )
            )
            .cornerRadius(4)
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: max(1, selectedPeriod.days / 5))) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    .font(.system(size: 10))
            }
        }
        .frame(height: 140)
    }

    // ================================================================
    // MARK: - Habit Completion
    // ================================================================

    struct HabitRateItem: Identifiable {
        let id = UUID()
        let habitName: String
        let rate: Double
        let color: String
    }

    private var habitCompletionData: [HabitRateItem] {
        habits.filter { !$0.isArchived }.prefix(5).compactMap { habit in
            // Only days the habit was due count, and none from before it existed.
            let firstDone = habit.completions.map(\.completedAt).min() ?? habit.createdAt
            let start = max(periodStart, min(habit.createdAt, firstDone).startOfDay)
            let days = (0..<selectedPeriod.days)
                .compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: .now) }
                .filter { $0 >= start }
            let done = days.filter { habit.isCompleted(on: $0) }.count
            let due = habit.habitFrequency == .weekly
                ? max(1, Int((Double(days.count) / 7).rounded()))
                : days.filter { habit.isScheduled(on: $0) && !($0.isToday && !habit.isCompletedToday) }.count
            guard due > 0 else { return nil }
            return HabitRateItem(habitName: habit.name, rate: min(1, Double(done) / Double(due)), color: habit.colorHex)
        }
    }

    private var habitCompletionChart: some View {
        Chart(habitCompletionData) { item in
            BarMark(
                x: .value("Rate", item.rate),
                y: .value("Habit", item.habitName)
            )
            .foregroundStyle(Color(hex: item.color).gradient)
            .cornerRadius(6)
            .annotation(position: .trailing) {
                Text("\(Int(item.rate * 100))%")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .chartXScale(domain: 0...1.15)   // leaves room for the percentages
        .chartXAxis(.hidden)
        .frame(height: CGFloat(habitCompletionData.count) * 40 + 20)
    }

    // ================================================================
    // MARK: - Focus Hours
    // ================================================================

    struct FocusDay: Identifiable {
        let id = UUID()
        let date: Date
        let hours: Double
    }

    private var focusDataPoints: [FocusDay] {
        var map: [Date: Double] = [:]
        for session in focusSessions where session.startedAt >= periodStart && session.wasCompleted {
            let day = session.startedAt.startOfDay
            map[day, default: 0] += Double(session.plannedDuration) / 3600.0
        }
        return map.map { FocusDay(date: $0.key, hours: $0.value) }
            .sorted { $0.date < $1.date }
    }

    private var focusBarChart: some View {
        Chart(focusDataPoints) { point in
            BarMark(
                x: .value("Date", point.date, unit: .day),
                y: .value("Hours", point.hours)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [ChronicleColors.focus, ChronicleColors.focus.opacity(0.4)],
                    startPoint: .top, endPoint: .bottom
                )
            )
            .cornerRadius(4)

            RuleMark(y: .value("Goal", 2.0))
                .foregroundStyle(.secondary.opacity(0.5))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                .annotation(position: .top, alignment: .leading) {
                    Text("2 h").font(.system(size: 9)).foregroundStyle(.secondary)
                }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: max(1, selectedPeriod.days / 5))) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    .font(.system(size: 10))
            }
        }
        .frame(height: 140)
    }

    // ================================================================
    // MARK: - Genre Donut
    // ================================================================

    struct GenreSlice: Identifiable {
        let id = UUID()
        let genre: String
        let count: Int
    }

    private var genreBreakdown: [GenreSlice] {
        var map: [String: Int] = [:]
        mediaItems.flatMap(\.genres).forEach { map[$0, default: 0] += 1 }
        return map.sorted { $0.value > $1.value }
            .prefix(6)
            .map { GenreSlice(genre: $0.key, count: $0.value) }
    }

    private var genreDonutChart: some View {
        VStack(spacing: ChronicleSpacing.m) {
            Chart(genreBreakdown) { slice in
                SectorMark(
                    angle: .value("Count", slice.count),
                    innerRadius: .ratio(0.55),
                    angularInset: 2
                )
                .cornerRadius(4)
                .foregroundStyle(by: .value("Genre", slice.genre))
            }
            .chartLegend(position: .bottom, alignment: .center, spacing: 8)
            .frame(height: 180)
        }
    }

    // ================================================================
    // MARK: - Summary Stats
    // ================================================================

    private var summaryStatsGrid: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Summary").sectionHeader()

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: ChronicleSpacing.m) {
                SummaryStatCard(
                    icon: "book.fill",
                    color: ChronicleColors.books,
                    value: totalPagesReadInPeriod,
                    label: "Pages Read"
                )
                SummaryStatCard(
                    icon: "timer",
                    color: ChronicleColors.focus,
                    value: totalFocusHoursInPeriod,
                    label: "Focus Hours"
                )
                SummaryStatCard(
                    icon: "pencil",
                    color: ChronicleColors.journal,
                    value: journalEntriesInPeriod,
                    label: "Journal Entries"
                )
                SummaryStatCard(
                    icon: "flame.fill",
                    color: ChronicleColors.habits,
                    value: habitCheckInsInPeriod,
                    label: "Habit Check-ins"
                )
            }
        }
    }

    private var totalPagesReadInPeriod: String {
        let total = books.flatMap(\.sessions)
            .filter { $0.startedAt >= periodStart }
            .reduce(0) { $0 + $1.pagesRead }
        return "\(total)"
    }

    private var totalFocusHoursInPeriod: String {
        let seconds = focusSessions
            .filter { $0.startedAt >= periodStart && $0.wasCompleted }
            .reduce(0) { $0 + $1.actualDuration }
        return String(format: "%.1f", Double(seconds) / 3600)
    }

    private var journalEntriesInPeriod: String {
        "\(entries.filter { $0.date >= periodStart }.count)"
    }

    private var habitCheckInsInPeriod: String {
        let total = habits.flatMap(\.completions)
            .filter { $0.completedAt >= periodStart }
            .count
        return "\(total)"
    }
}

// MARK: - Chart Card wrapper
private struct ChartCard<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            HStack(spacing: ChronicleSpacing.s) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
            }

            content()
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}

// MARK: - Summary stat card
private struct SummaryStatCard: View {
    let icon: String
    let color: Color
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .padding(ChronicleSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.06),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}
