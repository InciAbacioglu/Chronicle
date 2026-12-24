import SwiftUI
import SwiftData

/// Unified library — all tracked content, searchable and segmented.
struct LibraryView: View {

    @State private var selectedModule: LibrarySegment = .books
    @State private var searchText: String = ""
    @State private var showSearch = false
    @Namespace private var segmentNamespace
    @Environment(AppState.self) private var appState
    @Environment(\.moduleRegistry) private var registry

    enum LibrarySegment: String, CaseIterable, Identifiable {
        case books         = "Books"
        case entertainment = "Entertainment"
        case journal       = "Journal"
        case habits        = "Habits"
        case goals         = "Goals"
        case focus         = "Focus"
        case brain         = "Brain"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .books:         return "book.fill"
            case .entertainment: return "film.fill"
            case .journal:       return "pencil.and.outline"
            case .habits:        return "flame.fill"
            case .goals:         return "target"
            case .focus:         return "timer"
            case .brain:         return "lightbulb.fill"
            }
        }
        var color: Color {
            switch self {
            case .books:         return ChronicleColors.books
            case .entertainment: return ChronicleColors.entertainment
            case .journal:       return ChronicleColors.journal
            case .habits:        return ChronicleColors.habits
            case .goals:         return ChronicleColors.goals
            case .focus:         return ChronicleColors.focus
            case .brain:         return ChronicleColors.brain
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Segment selector
                segmentSelector
                    .padding(.top, ChronicleSpacing.s)

                // Content
                Group {
                    switch selectedModule {
                    case .books:         BooksLibraryView()
                    case .entertainment: EntertainmentLibraryView()
                    case .journal:       JournalLibraryView()
                    case .habits:        HabitsLibraryView()
                    case .goals:         GoalsLibraryView()
                    case .focus:         FocusLibraryView()
                    case .brain:         BrainLibraryView()
                    }
                }
                .id(selectedModule)
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal:   .move(edge: .leading).combined(with: .opacity)
                ))
                .animation(ChronicleAnimations.spring, value: selectedModule)
            }
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        withAnimation(ChronicleAnimations.spring) { showSearch.toggle() }
                    } label: {
                        Image(systemName: showSearch ? "xmark.circle.fill" : "magnifyingglass")
                    }
                }
            }
            .searchable(text: $searchText, isPresented: $showSearch, prompt: "Search everything…")
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 90) }
        }
    }

    // MARK: - Segment selector
    private var segmentSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: ChronicleSpacing.s) {
                ForEach(LibrarySegment.allCases) { segment in
                    segmentButton(segment)
                }
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            .padding(.vertical, ChronicleSpacing.xs)
        }
    }

    @ViewBuilder
    private func segmentButton(_ segment: LibrarySegment) -> some View {
        let isSelected = selectedModule == segment

        Button {
            ChronicleAnimations.selection()
            withAnimation(ChronicleAnimations.spring) { selectedModule = segment }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: segment.icon)
                    .font(.system(size: 12, weight: .semibold))
                if isSelected {
                    Text(segment.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                }
            }
            .foregroundStyle(isSelected ? .white : segment.color)
            .padding(.horizontal, isSelected ? 14 : 10)
            .padding(.vertical, 8)
            .background {
                if isSelected {
                    Capsule()
                        .fill(segment.color)
                        .matchedGeometryEffect(id: "segment", in: segmentNamespace)
                } else {
                    Capsule()
                        .fill(segment.color.opacity(0.1))
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Placeholder sub-views (each will be replaced by full module views in Phase 2)

struct BooksLibraryView: View {
    var body: some View { BooksHomeView() }
}

struct BookListView: View {
    let books: [Book]
    @Binding var statusFilter: ReadingStatus?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: ChronicleSpacing.s) {
                // Status filter bar
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ChronicleSpacing.s) {
                        filterChip(nil, label: "All")
                        ForEach(ReadingStatus.allCases) { status in
                            filterChip(status, label: status.label)
                        }
                    }
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                }

                ForEach(books) { book in
                    BookRowCard(book: book)
                        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                }
            }
            .padding(.vertical, ChronicleSpacing.m)
            .padding(.bottom, 90)
        }
    }

    @ViewBuilder
    private func filterChip(_ status: ReadingStatus?, label: String) -> some View {
        let isSelected = statusFilter == status
        Button {
            ChronicleAnimations.selection()
            withAnimation(ChronicleAnimations.spring) { statusFilter = status }
        } label: {
            Text(label)
                .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color.white : Color.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background {
                    Capsule().fill(isSelected ? ChronicleColors.books : Color(uiColor: .tertiarySystemFill))
                }
        }
        .buttonStyle(.plain)
    }
}

struct BookRowCard: View {
    let book: Book

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            // Cover
            Group {
                if let data = book.coverData, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    Rectangle()
                        .fill(ChronicleColors.books.opacity(0.15))
                        .overlay(Image(systemName: "book.closed").foregroundStyle(ChronicleColors.books))
                }
            }
            .frame(width: 48, height: 68)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            // Info
            VStack(alignment: .leading, spacing: 3) {
                Text(book.title)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(2)

                Text(book.authorDisplay)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: ChronicleSpacing.s) {
                    ModuleChip(moduleID: "books", icon: book.readingStatus.icon, label: book.readingStatus.label)

                    if let pages = book.pageCount, book.readingStatus == .reading {
                        Text("\(Int(book.progressFraction * 100))%")
                            .font(.system(size: 12, weight: .medium).monospacedDigit())
                            .foregroundStyle(ChronicleColors.books)
                    }
                }
            }

            Spacer()

            // Rating
            if let rating = book.rating {
                VStack(spacing: 2) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.yellow)
                    Text(String(format: "%.1f", rating))
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}

struct EntertainmentLibraryView: View {
    @Query(sort: \MediaItem.updatedAt, order: .reverse) private var items: [MediaItem]
    var body: some View {
        if items.isEmpty { EmptyStateView.entertainment { } }
        else {
            List(items) { item in
                HStack(spacing: ChronicleSpacing.m) {
                    AsyncImage(url: URL(string: item.posterURL ?? "")) { img in img.resizable().scaledToFill() }
                    placeholder: { Color(ChronicleColors.entertainment.opacity(0.1)) }
                    .frame(width: 44, height: 62).clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                        Text(item.mediaType.label).font(.system(size: 12)).foregroundStyle(.secondary)
                        ModuleChip(moduleID: "entertainment", icon: item.watchStatus.icon, label: item.watchStatus.label)
                    }
                    Spacer()
                    if let r = item.rating { StarRating(rating: r, size: 11) }
                }
                .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
        }
    }
}

struct JournalLibraryView: View {
    var body: some View { JournalHomeView() }
}

struct HabitsLibraryView: View {
    var body: some View { HabitsHomeView() }
}

struct GoalsLibraryView: View {
    var body: some View { GoalsHomeView() }
}

struct FocusLibraryView: View {
    var body: some View { FocusHomeView() }
}

struct BrainLibraryView: View {
    var body: some View { SecondBrainHomeView() }
}
