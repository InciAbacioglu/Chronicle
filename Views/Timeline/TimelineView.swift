import SwiftUI
import SwiftData

/// The heart of Chronicle — a unified, scrollable life timeline.
struct TimelineView: View {

    @Query(sort: \TimelineEvent.date, order: .reverse)
    private var allEvents: [TimelineEvent]

    @State private var viewMode: ViewMode = .all
    @State private var isLoading: Bool = false
    @State private var showFilter = false
    @State private var activeModuleFilters: Set<String> = []   // empty = show all
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var context
    @AppStorage("chronicle.hidePrivateFromTimeline") private var hidePrivate = true

    enum ViewMode: String, CaseIterable {
        case all = "All Time", day = "Today", week = "This Week", month = "This Month", year = "This Year"

        func contains(_ date: Date) -> Bool {
            let cal = Calendar.current
            switch self {
            case .all:   return true
            case .day:   return cal.isDateInToday(date)
            case .week:  return cal.isDate(date, equalTo: .now, toGranularity: .weekOfYear)
            case .month: return cal.isDate(date, equalTo: .now, toGranularity: .month)
            case .year:  return cal.isDate(date, equalTo: .now, toGranularity: .year)
            }
        }
    }

    private var hasActiveFilter: Bool { !activeModuleFilters.isEmpty }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                if allEvents.isEmpty && !isLoading {
                    EmptyStateView.timeline()
                        .padding(.bottom, 120)
                } else {
                    timelineContent
                }
            }
            .navigationTitle("Timeline")
            .navigationBarTitleDisplayMode(.large)
            .toolbar { toolbarContent }
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 90)   // tab bar clearance
            }
            .sheet(isPresented: $showFilter) {
                TimelineFilterSheet(activeFilters: $activeModuleFilters)
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(ChronicleSpacing.largeRadius)
            }
        }
    }

    // MARK: - Timeline content
    @ViewBuilder
    private var timelineContent: some View {
        let days = groupedDays
        if days.isEmpty {
            ContentUnavailableView("Nothing here", systemImage: "line.3.horizontal.decrease.circle",
                                   description: Text("Try another period or clear the filter."))
        }
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                ForEach(days, id: \.0) { day, events in
                    Section {
                        VStack(spacing: ChronicleSpacing.s) {
                            ForEach(events) { event in
                                TimelineEventRow(event: event)
                                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                                    .contextMenu {
                                        Button("Remove from Timeline", systemImage: "trash", role: .destructive) {
                                            context.delete(event)
                                            try? context.save()
                                        }
                                    }
                                    .slideIn()
                            }
                        }
                        .padding(.vertical, ChronicleSpacing.s)
                    } header: {
                        TimelineDayHeader(date: day, eventCount: events.count)
                    }
                }
            }
            .padding(.top, ChronicleSpacing.s)
            .padding(.bottom, 90)
        }
    }

    // MARK: - Grouping
    private var groupedDays: [(Date, [TimelineEvent])] {
        let visible = allEvents.filter { event in
            guard !(event.isPrivate && hidePrivate), viewMode.contains(event.date) else { return false }
            guard !activeModuleFilters.isEmpty else { return true }
            return activeModuleFilters.contains(event.sourceModuleID)
        }
        let grouped = Dictionary(grouping: visible.prefix(500)) { $0.date.startOfDay }
        return grouped
            .sorted { $0.key > $1.key }
            .map { ($0.key, $0.value.sorted { $0.date > $1.date }) }
    }

    // MARK: - Toolbar
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Menu {
                ForEach(ViewMode.allCases, id: \.self) { mode in
                    Button {
                        withAnimation(ChronicleAnimations.spring) { viewMode = mode }
                    } label: {
                        if mode == viewMode {
                            Label(mode.rawValue, systemImage: "checkmark")
                        } else {
                            Text(mode.rawValue)
                        }
                    }
                }
            } label: {
                Image(systemName: "calendar")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(viewMode == .all ? Color.primary : appState.accentColor)
            }
        }

        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                ChronicleAnimations.impact(.light)
                showFilter = true
            } label: {
                Image(systemName: hasActiveFilter ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(hasActiveFilter ? appState.accentColor : Color.primary)
            }
        }
    }
}

// MARK: - Day Section Header
private struct TimelineDayHeader: View {
    let date: Date
    let eventCount: Int

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 1) {
                Text(date.relativeLabel)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)

                if !date.isToday {
                    Text(date.monthYearLabel)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            Text("\(eventCount) \(eventCount == 1 ? "event" : "events")")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.quaternary)
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        .padding(.vertical, ChronicleSpacing.s)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Event Row
struct TimelineEventRow: View {
    let event: TimelineEvent

    private var moduleColor: Color { ChronicleColors.module(for: event.sourceModuleID) }

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            // Module color indicator + icon
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(moduleColor.opacity(0.12))
                    .frame(width: 38, height: 38)

                Image(systemName: event.type?.icon ?? "circle.fill")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(moduleColor)
            }

            // Content
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                if let sub = event.subtitle {
                    Text(sub)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            // Time + thumbnail
            VStack(alignment: .trailing, spacing: 4) {
                Text(event.date.timeLabel)
                    .font(.system(size: 11, weight: .regular).monospacedDigit())
                    .foregroundStyle(.tertiary)

                if let data = event.thumbnailData, let ui = UIImage(data: data) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 32, height: 32)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
            }
        }
        .padding(ChronicleSpacing.m)
        .background {
            RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        }
    }
}

// MARK: - Timeline Filter Sheet
private struct TimelineFilterSheet: View {
    @Binding var activeFilters: Set<String>
    @Environment(\.dismiss) private var dismiss

    // All possible module IDs + their display info
    private let moduleOptions: [(id: String, name: String, icon: String, color: Color)] = [
        ("books",         "Books",         "book.fill",          ChronicleColors.books),
        ("entertainment", "Entertainment", "film.fill",          ChronicleColors.entertainment),
        ("journal",       "Journal",       "pencil.and.outline", ChronicleColors.journal),
        ("habits",        "Habits",        "flame.fill",         ChronicleColors.habits),
        ("goals",         "Goals",         "target",             ChronicleColors.goals),
        ("focus",         "Focus",         "timer",              ChronicleColors.focus),
        ("brain",         "Brain",         "lightbulb.fill",     ChronicleColors.brain),
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: ChronicleSpacing.xl2) {
                // All / Clear
                HStack(spacing: ChronicleSpacing.m) {
                    Button {
                        ChronicleAnimations.selection()
                        withAnimation(ChronicleAnimations.spring) { activeFilters.removeAll() }
                    } label: {
                        Text("Show All")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(activeFilters.isEmpty ? Color.white : Color.secondary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .background(activeFilters.isEmpty ? AnyShapeStyle(Color.primary) : AnyShapeStyle(Color(uiColor: .systemFill)),
                                        in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    if !activeFilters.isEmpty {
                        Text("\(activeFilters.count) filter\(activeFilters.count == 1 ? "" : "s") active")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.top, ChronicleSpacing.m)

                // Module chips grid
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                    spacing: ChronicleSpacing.m
                ) {
                    ForEach(moduleOptions, id: \.id) { option in
                        let isSelected = activeFilters.contains(option.id)
                        Button {
                            ChronicleAnimations.selection()
                            withAnimation(ChronicleAnimations.spring) {
                                if isSelected { activeFilters.remove(option.id) }
                                else          { activeFilters.insert(option.id) }
                            }
                        } label: {
                            VStack(spacing: 6) {
                                ZStack {
                                    Circle()
                                        .fill(isSelected ? option.color : option.color.opacity(0.1))
                                        .frame(width: 48, height: 48)
                                    Image(systemName: option.icon)
                                        .font(.system(size: 20))
                                        .foregroundStyle(isSelected ? .white : option.color)
                                }
                                Text(option.name)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(isSelected ? option.color : Color.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, ChronicleSpacing.m)
                            .background(isSelected ? option.color.opacity(0.08) : Color(uiColor: .secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                Spacer()
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Filter Timeline")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}
