// ⚠️  This file belongs to the ChronicleWidgets EXTENSION TARGET — NOT the main app.
//     In Xcode: File → New → Target → Widget Extension named "ChronicleWidgets"
//     Then move this file to that target's membership.
//     See project.yml for the XcodeGen config.

import WidgetKit
import SwiftUI
import SwiftData

// ============================================================
// MARK: - Shared Widget Colors / Helpers
// ============================================================

private extension Color {
    static let widgetBackground = Color(uiColor: .systemBackground)
}

// ============================================================
// MARK: 1. Habit Streak Widget
// ============================================================

struct HabitStreakEntry: TimelineEntry {
    let date: Date
    let habitName: String
    let streak: Int
    let isCompletedToday: Bool
    let accentHex: String
}

struct HabitStreakProvider: TimelineProvider {

    func placeholder(in context: Context) -> HabitStreakEntry {
        HabitStreakEntry(date: .now, habitName: "Morning Run",
                         streak: 14, isCompletedToday: false, accentHex: "#8B5CF6")
    }

    func getSnapshot(in context: Context, completion: @escaping (HabitStreakEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HabitStreakEntry>) -> Void) {
        // TODO: Fetch longest-streak habit from SwiftData via App Group container
        // let container = try? ModelContainer(for: Habit.self, configurations: .init(groupContainer: .identifier("group.com.yourapp.chronicle")))
        let entry = placeholder(in: context)
        let refresh = Calendar.current.startOfDay(for: .now).addingTimeInterval(86400)
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

struct HabitStreakWidgetView: View {
    let entry: HabitStreakEntry
    @Environment(\.widgetFamily) private var family

    private var accent: Color { Color(hex: entry.accentHex) }

    var body: some View {
        ZStack {
            ContainerRelativeShape()
                .fill(accent.opacity(0.08))

            switch family {
            case .systemSmall:
                smallLayout
            default:
                mediumLayout
            }
        }
    }

    // Small: ring + streak count
    private var smallLayout: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(accent.opacity(0.2), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: entry.isCompletedToday ? 1.0 : 0.6)
                    .stroke(accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 1) {
                    Text("\(entry.streak)")
                        .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(accent)
                    Text("days")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 72, height: 72)

            Text(entry.habitName)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .foregroundStyle(.primary)
        }
        .padding(12)
    }

    // Medium: icon + name + streak + check indicator
    private var mediumLayout: some View {
        HStack(spacing: 16) {
            // Ring
            ZStack {
                Circle()
                    .stroke(accent.opacity(0.15), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: entry.isCompletedToday ? 1.0 : 0.65)
                    .stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 1) {
                    Text("\(entry.streak)")
                        .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(accent)
                    Text("days")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 80, height: 80)

            VStack(alignment: .leading, spacing: 6) {
                Text("🔥 Streak")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(entry.habitName)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .lineLimit(2)
                HStack(spacing: 4) {
                    Image(systemName: entry.isCompletedToday ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(entry.isCompletedToday ? Color.green : Color.secondary)
                        .font(.system(size: 14))
                    Text(entry.isCompletedToday ? "Done today!" : "Tap to log today")
                        .font(.system(size: 12))
                        .foregroundStyle(entry.isCompletedToday ? Color.green : Color.secondary)
                }
            }

            Spacer()
        }
        .padding(16)
    }
}

struct HabitStreakWidget: Widget {
    static let kind = "com.chronicle.HabitStreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: HabitStreakProvider()) { entry in
            HabitStreakWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Habit Streak")
        .description("Track your longest active habit streak at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// ============================================================
// MARK: 2. Reading Progress Widget
// ============================================================

struct ReadingProgressEntry: TimelineEntry {
    let date: Date
    let bookTitle: String
    let author: String
    let pagesRead: Int
    let totalPages: Int
    let progressFraction: Double
}

struct ReadingProgressProvider: TimelineProvider {

    func placeholder(in context: Context) -> ReadingProgressEntry {
        ReadingProgressEntry(date: .now, bookTitle: "Project Hail Mary",
                             author: "Andy Weir", pagesRead: 220, totalPages: 476,
                             progressFraction: 220.0/476.0)
    }

    func getSnapshot(in context: Context, completion: @escaping (ReadingProgressEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingProgressEntry>) -> Void) {
        // TODO: Fetch currently-reading book from SwiftData App Group container
        let entry = placeholder(in: context)
        let refresh = Calendar.current.date(byAdding: .hour, value: 1, to: .now)!
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

struct ReadingProgressWidgetView: View {
    let entry: ReadingProgressEntry

    private let accent = Color(hex: "#F59E0B")

    var body: some View {
        HStack(spacing: 14) {
            // Progress ring
            ZStack {
                Circle()
                    .stroke(accent.opacity(0.15), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: entry.progressFraction)
                    .stroke(accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(entry.progressFraction * 100))%")
                    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(accent)
            }
            .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: 5) {
                Text("Reading Now")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(entry.bookTitle)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .lineLimit(2)
                Text(entry.author)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text("\(entry.pagesRead) / \(entry.totalPages) pages")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(accent)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .containerBackground(Color(hex: "#F59E0B").opacity(0.06), for: .widget)
    }
}

struct ReadingProgressWidget: Widget {
    static let kind = "com.chronicle.ReadingProgressWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: ReadingProgressProvider()) { entry in
            ReadingProgressWidgetView(entry: entry)
        }
        .configurationDisplayName("Reading Progress")
        .description("See how far you've gotten in your current book.")
        .supportedFamilies([.systemMedium])
    }
}

// ============================================================
// MARK: 3. Focus Timer Widget
// ============================================================

struct FocusTimerEntry: TimelineEntry {
    let date: Date
    let isActive: Bool
    let minutesRemaining: Int
    let sessionType: String
    let completedToday: Int
}

struct FocusTimerProvider: TimelineProvider {

    func placeholder(in context: Context) -> FocusTimerEntry {
        FocusTimerEntry(date: .now, isActive: false, minutesRemaining: 25,
                        sessionType: "Deep Work", completedToday: 3)
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusTimerEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusTimerEntry>) -> Void) {
        // TODO: Read from shared UserDefaults (App Group) for live timer state
        let entry = placeholder(in: context)
        completion(Timeline(entries: [entry], policy: .atEnd))
    }
}

struct FocusTimerWidgetView: View {
    let entry: FocusTimerEntry

    private let accent = Color(hex: "#F97316")

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: entry.isActive ? "timer" : "timer")
                .font(.system(size: 20))
                .foregroundStyle(accent)

            if entry.isActive {
                Text("\(entry.minutesRemaining)m")
                    .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(accent)
                Text("remaining")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            } else {
                Text("\(entry.completedToday)")
                    .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(accent)
                Text("sessions today")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .containerBackground(accent.opacity(0.08), for: .widget)
    }
}

struct FocusTimerWidget: Widget {
    static let kind = "com.chronicle.FocusTimerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: FocusTimerProvider()) { entry in
            FocusTimerWidgetView(entry: entry)
        }
        .configurationDisplayName("Focus Timer")
        .description("See your active focus session or today's session count.")
        .supportedFamilies([.systemSmall])
    }
}

// ============================================================
// MARK: 4. Timeline Today Widget
// ============================================================

struct TimelineTodayEntry: TimelineEntry {
    let date: Date
    let events: [(icon: String, title: String, moduleColor: String)]
}

struct TimelineTodayProvider: TimelineProvider {

    func placeholder(in context: Context) -> TimelineTodayEntry {
        TimelineTodayEntry(date: .now, events: [
            (icon: "book.fill", title: "Finished Chapter 12",   moduleColor: "#F59E0B"),
            (icon: "flame.fill", title: "Morning Run ✓",         moduleColor: "#8B5CF6"),
            (icon: "pencil",    title: "Daily Journal entry",   moduleColor: "#10B981"),
            (icon: "timer",     title: "2hr Deep Work session", moduleColor: "#F97316"),
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (TimelineTodayEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TimelineTodayEntry>) -> Void) {
        // TODO: Fetch today's TimelineEvent objects from SwiftData App Group
        let entry = placeholder(in: context)
        let refresh = Calendar.current.date(byAdding: .hour, value: 1, to: .now)!
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

struct TimelineTodayWidgetView: View {
    let entry: TimelineTodayEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("Today")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                Spacer()
                Text(entry.date, style: .date)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, 10)

            // Events
            if entry.events.isEmpty {
                Text("Nothing logged yet today.")
                    .font(.system(size: 12))
                    .foregroundStyle(.tertiary)
            } else {
                ForEach(Array(entry.events.prefix(4).enumerated()), id: \.offset) { _, event in
                    HStack(spacing: 8) {
                        Image(systemName: event.icon)
                            .font(.system(size: 11))
                            .foregroundStyle(Color(hex: event.moduleColor))
                            .frame(width: 18)
                        Text(event.title)
                            .font(.system(size: 12, weight: .medium))
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .containerBackground(Color(uiColor: .secondarySystemBackground), for: .widget)
    }
}

struct TimelineTodayWidget: Widget {
    static let kind = "com.chronicle.TimelineTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: TimelineTodayProvider()) { entry in
            TimelineTodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Today's Timeline")
        .description("A snapshot of everything you've logged today.")
        .supportedFamilies([.systemLarge, .systemMedium])
    }
}

// ============================================================
// MARK: - Widget Bundle
// ============================================================

@main
struct ChronicleWidgetBundle: WidgetBundle {
    var body: some Widget {
        HabitStreakWidget()
        ReadingProgressWidget()
        FocusTimerWidget()
        TimelineTodayWidget()
    }
}
