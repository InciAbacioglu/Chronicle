import SwiftUI
import SwiftData

/// Unified library — all tracked content, searchable and segmented.
struct LibraryView: View {

    @State private var showSearch = false
    @Namespace private var segmentNamespace
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                segmentSelector
                Button { showSearch = true } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Search everything")
                .padding(.trailing, ChronicleSpacing.s)
            }
            .background(Color(uiColor: .systemGroupedBackground))

            // Every module brings its own navigation.
            Group {
                switch appState.librarySegment {
                case .books:         BooksHomeView()
                case .entertainment: EntertainmentHomeView()
                case .journal:       JournalHomeView()
                case .habits:        HabitsHomeView()
                case .goals:         GoalsHomeView()
                case .focus:         FocusHomeView()
                case .brain:         SecondBrainHomeView()
                }
            }
            .id(appState.librarySegment)
        }
        .sheet(isPresented: $showSearch) {
            GlobalSearchView()
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(ChronicleSpacing.largeRadius)
        }
    }

    // MARK: - Segment selector
    private var segmentSelector: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ChronicleSpacing.s) {
                    ForEach(appState.enabledSegments) { segment in
                        segmentButton(segment).id(segment)
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.vertical, ChronicleSpacing.xs)
            }
            .onChange(of: appState.librarySegment, initial: true) { _, segment in
                // Wait for the label to appear, or the button is still its small size.
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(100))
                    withAnimation(ChronicleAnimations.spring) { proxy.scrollTo(segment, anchor: .center) }
                }
            }
        }
    }

    @ViewBuilder
    private func segmentButton(_ segment: LibrarySegment) -> some View {
        let isSelected = appState.librarySegment == segment

        Button {
            ChronicleAnimations.selection()
            withAnimation(ChronicleAnimations.spring) { appState.librarySegment = segment }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: segment.icon)
                    .font(.system(size: 12, weight: .semibold))
                if isSelected {
                    Text(segment.label)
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
        .accessibilityLabel(segment.label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Book row
struct BookRowCard: View {
    let book: Book

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            // Cover
            Group {
                if let data = book.coverData, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    AsyncImage(url: URL(string: book.coverURL ?? "")) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Rectangle()
                            .fill(ChronicleColors.books.opacity(0.15))
                            .overlay(Image(systemName: "book.closed").foregroundStyle(ChronicleColors.books))
                    }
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

                    if book.pageCount != nil, book.readingStatus == .reading {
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
