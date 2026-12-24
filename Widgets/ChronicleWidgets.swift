import WidgetKit
import SwiftUI

// All widgets show the same snapshot, which the app writes to the App Group.

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct SnapshotProvider: TimelineProvider {

    /// Shown in the widget gallery only.
    static let example = WidgetSnapshot(
        habit: .init(name: "Morning walk", streak: 14, lastCompleted: .now, colorHex: "8B5CF6"),
        book: .init(title: "Project Hail Mary", author: "Andy Weir", currentPage: 220, totalPages: 476),
        focusDates: [.now, .now, .now],
        events: [
            .init(date: .now, icon: "book.fill", title: "Read 24 pages", moduleID: "books"),
            .init(date: .now, icon: "flame.fill", title: "Completed “Morning walk”", moduleID: "habits"),
            .init(date: .now, icon: "timer", title: "Deep Work session completed", moduleID: "focus"),
        ])

    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: .now, snapshot: Self.example)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(SnapshotEntry(date: .now, snapshot: context.isPreview ? Self.example : .load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        // The app reloads the widgets when something changes. The second entry only
        // clears "today" at midnight.
        let snapshot = WidgetSnapshot.load()
        let midnight = Calendar.current.startOfDay(for: .now.addingTimeInterval(86_400 + 3_600))
        completion(Timeline(entries: [
            SnapshotEntry(date: .now, snapshot: snapshot),
            SnapshotEntry(date: midnight, snapshot: snapshot),
        ], policy: .atEnd))
    }
}

// MARK: - Shared pieces

private struct WidgetRing<Label: View>: View {
    let progress: Double
    let color: Color
    @ViewBuilder let label: Label

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.18), lineWidth: 6)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            label
        }
    }
}

private struct WidgetEmpty: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 22)).foregroundStyle(color)
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 1. Habit streak

struct HabitStreakWidgetView: View {
    let entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let habit = entry.snapshot.habit {
            let color = Color(hex: habit.colorHex)
            let done = entry.snapshot.habitDone(on: entry.date)
            let ring = WidgetRing(progress: done ? 1 : 0, color: color) {
                VStack(spacing: 0) {
                    Text("\(habit.streak)")
                        .font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(color)
                    Text("streak").font(.system(size: 9)).foregroundStyle(.secondary)
                }
            }
            .frame(width: 74, height: 74)

            if family == .systemSmall {
                VStack(spacing: 8) {
                    ring
                    Text(habit.name).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                }
            } else {
                HStack(spacing: 16) {
                    ring
                    VStack(alignment: .leading, spacing: 6) {
                        Text(habit.name)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .lineLimit(2)
                        Label(done ? "Done today" : "Not done yet today",
                              systemImage: done ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 12))
                            .foregroundStyle(done ? .green : .secondary)
                    }
                    Spacer(minLength: 0)
                }
            }
        } else {
            WidgetEmpty(icon: "flame", text: "Add a habit to see its streak", color: ChronicleColors.habits)
        }
    }
}

struct HabitStreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.chronicle.HabitStreakWidget", provider: SnapshotProvider()) { entry in
            HabitStreakWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "chronicle://habits"))
        }
        .configurationDisplayName("Habit Streak")
        .description("Your longest active habit streak.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 2. Reading progress

struct ReadingProgressWidgetView: View {
    let entry: SnapshotEntry

    var body: some View {
        if let book = entry.snapshot.book {
            HStack(spacing: 14) {
                if let total = book.totalPages, total > 0 {
                    let fraction = min(1, Double(book.currentPage) / Double(total))
                    WidgetRing(progress: fraction, color: ChronicleColors.books) {
                        Text("\(Int(fraction * 100))%")
                            .font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(ChronicleColors.books)
                    }
                    .frame(width: 66, height: 66)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Reading now").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                    Text(book.title).font(.system(size: 15, weight: .bold, design: .rounded)).lineLimit(2)
                    Text(book.author).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
                    Text(book.totalPages.map { "\(book.currentPage) / \($0) pages" } ?? "Page \(book.currentPage)")
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(ChronicleColors.books)
                }
                Spacer(minLength: 0)
            }
        } else {
            WidgetEmpty(icon: "book", text: "Mark a book as reading to follow it here", color: ChronicleColors.books)
        }
    }
}

struct ReadingProgressWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.chronicle.ReadingProgressWidget", provider: SnapshotProvider()) { entry in
            ReadingProgressWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "chronicle://books"))
        }
        .configurationDisplayName("Reading Progress")
        .description("How far you are in your current book.")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - 3. Focus sessions today

struct FocusTodayWidgetView: View {
    let entry: SnapshotEntry

    var body: some View {
        let count = entry.snapshot.focusCount(on: entry.date)
        VStack(spacing: 4) {
            Image(systemName: "timer").font(.system(size: 20)).foregroundStyle(ChronicleColors.focus)
            Text("\(count)")
                .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(ChronicleColors.focus)
            Text(count == 1 ? "session today" : "sessions today")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }
}

struct FocusTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.chronicle.FocusTimerWidget", provider: SnapshotProvider()) { entry in
            FocusTodayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "chronicle://focus"))
        }
        .configurationDisplayName("Focus Today")
        .description("The focus sessions you finished today.")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - 4. Today's timeline

struct TimelineTodayWidgetView: View {
    let entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let events = entry.snapshot.events(on: entry.date).prefix(family == .systemLarge ? 8 : 3)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today").font(.system(size: 15, weight: .bold, design: .rounded))
                Spacer()
                Text(entry.date, format: .dateTime.day().month())
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            if events.isEmpty {
                Text("Nothing logged yet.").font(.system(size: 13)).foregroundStyle(.secondary)
            }
            ForEach(Array(events.enumerated()), id: \.offset) { _, event in
                HStack(spacing: 8) {
                    Image(systemName: event.icon)
                        .font(.system(size: 12))
                        .foregroundStyle(ChronicleColors.module(for: event.moduleID))
                        .frame(width: 18)
                    Text(event.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                    Spacer(minLength: 0)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct TimelineTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.chronicle.TimelineTodayWidget", provider: SnapshotProvider()) { entry in
            TimelineTodayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "chronicle://timeline"))
        }
        .configurationDisplayName("Today's Timeline")
        .description("What you've logged today. Private entries are left out.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

@main
struct ChronicleWidgetBundle: WidgetBundle {
    var body: some Widget {
        HabitStreakWidget()
        ReadingProgressWidget()
        FocusTodayWidget()
        TimelineTodayWidget()
        FocusLiveActivityWidget()
    }
}
