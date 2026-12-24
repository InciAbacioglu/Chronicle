import SwiftUI
import SwiftData

struct BooksHomeView: View {
    @State private var vm = BooksViewModel()
    @State private var showSearch    = false
    @State private var selectedBook: Book? = nil
    @State private var showGoalEditor = false
    @Query private var profiles: [UserProfile]
    private var profile: UserProfile? { profiles.first }
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {
                    statsRow
                    if !vm.currentlyReading.isEmpty { currentlyReadingSection }
                    readingGoalSection
                    if !vm.recentlyFinished.isEmpty { recentlyFinishedSection }
                    allBooksSection
                    Spacer(minLength: 90)
                }
                .padding(.top, ChronicleSpacing.m)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Books")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSearch = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(ChronicleColors.books)
                    }
                }
            }
            .onAppear { vm.load(context: context) }
            .sheet(isPresented: $showSearch, onDismiss: { vm.load(context: context) }) {
                BookSearchView()
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(ChronicleSpacing.largeRadius)
            }
            .navigationDestination(item: $selectedBook) { book in
                BookDetailView(book: book)
                    .onDisappear { vm.load(context: context) }
            }
        }
    }

    // MARK: - Stats Row
    private var statsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: ChronicleSpacing.m) {
                bookStatChip(icon: "books.vertical.fill",  value: "\(vm.books.count)",         label: "Library")
                bookStatChip(icon: "book.fill",            value: "\(vm.readingCount)",         label: "Reading")
                bookStatChip(icon: "checkmark.circle.fill",value: "\(vm.readCount)",            label: "Finished")
                bookStatChip(icon: "doc.text.fill",        value: "\(vm.totalPagesRead)",       label: "Pages")
                if vm.averageRating > 0 {
                    bookStatChip(icon: "star.fill", value: String(format: "%.1f", vm.averageRating), label: "Avg Rating")
                }
                bookStatChip(icon: "clock.badge.checkmark",value: "\(weeklyReadingDays)d",     label: "This Week")
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        }
    }

    private func bookStatChip(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(ChronicleColors.books)
            Text(value)
                .font(.system(size: 17, weight: .bold, design: .rounded).monospacedDigit())
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, ChronicleSpacing.l)
        .padding(.vertical, ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }

    private var weeklyReadingDays: Int {
        let weekStart = Date.now.addingTimeInterval(-7 * 86_400)
        let days = Set(
            vm.books.flatMap(\.sessions)
                .filter { $0.startedAt >= weekStart }
                .map { Calendar.current.startOfDay(for: $0.startedAt) }
        )
        return days.count
    }

    // MARK: - Currently Reading
    private var currentlyReadingSection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Continue Reading").sectionHeader()
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ChronicleSpacing.m) {
                    ForEach(vm.currentlyReading.prefix(6)) { book in
                        CurrentlyReadingCard(book: book)
                            .onTapGesture { selectedBook = book }
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
        }
    }

    // MARK: - Reading Goal Card
    @ViewBuilder
    private var readingGoalSection: some View {
        let yearGoal = profile?.yearReadingGoal ?? 24
        let readThisYear = vm.books.filter {
            guard let fin = $0.finishedAt else { return false }
            return Calendar.current.isDate(fin, equalTo: .now, toGranularity: .year)
        }.count
        let fraction = min(1.0, Double(readThisYear) / Double(yearGoal))

        ChronicleCard(moduleColor: ChronicleColors.books) {
            HStack(spacing: ChronicleSpacing.l) {
                VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                    HStack {
                        Text("Reading Goal")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            showGoalEditor = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                    }

                    Text("\(readThisYear) of \(yearGoal) books")
                        .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(ChronicleColors.books.opacity(0.15))
                            Capsule()
                                .fill(LinearGradient(
                                    colors: [ChronicleColors.books, ChronicleColors.books.opacity(0.6)],
                                    startPoint: .leading, endPoint: .trailing
                                ))
                                .frame(width: geo.size.width * fraction)
                                .animation(ChronicleAnimations.springLarge, value: fraction)
                        }
                    }
                    .frame(height: 5)

                    Text(yearGoalSubtitle(read: readThisYear, goal: yearGoal))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                StatRing(progress: fraction, lineWidth: 7, color: ChronicleColors.books) {
                    VStack(spacing: 1) {
                        Text("\(Int(fraction * 100))%")
                            .font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(ChronicleColors.books)
                        Text("done")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(width: 70, height: 70)
            }
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        .sheet(isPresented: $showGoalEditor) {
            YearGoalEditorSheet(profile: profile)
                .presentationDetents([.height(260)])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(ChronicleSpacing.largeRadius)
        }
    }

    private func yearGoalSubtitle(read: Int, goal: Int) -> String {
        let remaining = goal - read
        let yearEnd = Calendar.current.dateInterval(of: .year, for: .now)?.end ?? .now
        let weeksLeft = Calendar.current.dateComponents([.weekOfYear], from: .now, to: yearEnd).weekOfYear ?? 1
        if remaining <= 0 { return "🎉 Goal reached! Incredible!" }
        let pace = Double(remaining) / Double(max(1, weeksLeft))
        // Late in the year the pace turns silly, so just say what is left.
        if weeksLeft < 1 || pace > 2 { return "\(remaining) more to reach your goal" }
        return String(format: "%.1f books/week to reach your goal", pace)
    }

    // MARK: - Recently Finished
    private var recentlyFinishedSection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Recently Finished").sectionHeader()
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ChronicleSpacing.m) {
                    ForEach(vm.recentlyFinished) { book in
                        FinishedBookCard(book: book)
                            .onTapGesture { selectedBook = book }
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
        }
    }

    // MARK: - All Books
    @ViewBuilder
    private var allBooksSection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            HStack {
                Text("My Library").sectionHeader()
                Spacer()
                if !vm.books.isEmpty {
                    Text("\(vm.books.count) books")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.quaternary)
                }
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)

            if vm.books.isEmpty {
                EmptyStateView.books { showSearch = true }
            } else {
                // Status filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ChronicleSpacing.s) {
                        statusChip(nil, label: "All")
                        ForEach(ReadingStatus.allCases) { status in
                            statusChip(status, label: status.label)
                        }
                    }
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                }

                LazyVStack(spacing: ChronicleSpacing.s) {
                    ForEach(vm.filtered.prefix(200)) { book in
                        BookRowCard(book: book)
                            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                            .onTapGesture { selectedBook = book }
                            .slideIn()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func statusChip(_ status: ReadingStatus?, label: String) -> some View {
        let selected = vm.statusFilter == status
        Button {
            ChronicleAnimations.selection()
            withAnimation(ChronicleAnimations.spring) { vm.statusFilter = status }
        } label: {
            Text(label)
                .font(.system(size: 13, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.white : Color.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(selected ? ChronicleColors.books : Color(uiColor: .systemFill),
                            in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Year Goal Editor Sheet
private struct YearGoalEditorSheet: View {
    let profile: UserProfile?
    @State private var goal: Int = 24
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(spacing: ChronicleSpacing.xl2) {
            // Header
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(uiColor: .systemFill))
                .frame(width: 36, height: 5)
                .padding(.top, ChronicleSpacing.m)

            Text("Reading Goal")
                .font(.system(size: 18, weight: .bold, design: .rounded))

            // Stepper
            HStack(spacing: ChronicleSpacing.xl2) {
                Button {
                    if goal > 1 {
                        ChronicleAnimations.impact(.light)
                        goal -= 1
                    }
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(ChronicleColors.books)
                }

                Text("\(goal)")
                    .font(.system(size: 52, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(ChronicleColors.books)
                    .frame(minWidth: 80)
                    .contentTransition(.numericText())
                    .animation(ChronicleAnimations.spring, value: goal)

                Button {
                    ChronicleAnimations.impact(.light)
                    goal += 1
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(ChronicleColors.books)
                }
            }

            Text("books in \(Calendar.current.component(.year, from: .now))")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)

            Button {
                if let p = profile {
                    p.yearReadingGoal = goal
                    try? context.save()
                }
                ChronicleAnimations.notification(.success)
                dismiss()
            } label: {
                Text("Save Goal")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, ChronicleSpacing.l)
                    .background(ChronicleColors.books, in: Capsule())
            }
            .padding(.horizontal, ChronicleSpacing.xl2)

            Spacer()
        }
        .onAppear { goal = profile?.yearReadingGoal ?? 24 }
    }
}

// MARK: - Currently Reading Card
private struct CurrentlyReadingCard: View {
    let book: Book

    var body: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
            // Cover
            ZStack(alignment: .bottom) {
                Group {
                    if let data = book.coverData, let ui = UIImage(data: data) {
                        Image(uiImage: ui).resizable().scaledToFill()
                    } else if let url = book.coverURL {
                        AsyncImage(url: URL(string: url)) { img in img.resizable().scaledToFill() }
                        placeholder: { coverPlaceholder }
                    } else {
                        coverPlaceholder
                    }
                }
                .frame(width: 110, height: 158)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: .black.opacity(0.2), radius: 6, y: 3)

                // Progress bar overlay
                if let total = book.pageCount, total > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Rectangle().fill(.black.opacity(0.4))
                            Rectangle()
                                .fill(ChronicleColors.books)
                                .frame(width: geo.size.width * book.progressFraction)
                        }
                    }
                    .frame(height: 3)
                    .clipShape(RoundedRectangle(cornerRadius: 1.5))
                }
            }

            Text(book.title)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(2)
                .frame(width: 110, alignment: .leading)

            if !book.authors.isEmpty {
                Text(book.authorDisplay)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .frame(width: 110, alignment: .leading)
            }

            if let total = book.pageCount, total > 0 {
                Text("\(Int(book.progressFraction * 100))%")
                    .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(ChronicleColors.books)
            }
        }
    }

    private var coverPlaceholder: some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(ChronicleColors.books.opacity(0.12))
            .overlay(Image(systemName: "book.closed").font(.title2).foregroundStyle(ChronicleColors.books))
    }
}

// MARK: - Finished Book Card
private struct FinishedBookCard: View {
    let book: Book

    var body: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
            ZStack(alignment: .topTrailing) {
                // Cover
                Group {
                    if let data = book.coverData, let ui = UIImage(data: data) {
                        Image(uiImage: ui).resizable().scaledToFill()
                    } else if let url = book.coverURL {
                        AsyncImage(url: URL(string: url)) { img in img.resizable().scaledToFill() }
                        placeholder: {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(ChronicleColors.books.opacity(0.12))
                        }
                    } else {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(ChronicleColors.books.opacity(0.12))
                            .overlay(Image(systemName: "book.closed").foregroundStyle(ChronicleColors.books))
                    }
                }
                .frame(width: 90, height: 128)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 4, y: 2)

                // Checkmark badge
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.green)
                    .background(Circle().fill(Color(uiColor: .systemBackground)).padding(2))
                    .offset(x: 6, y: -6)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(book.title)
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(2)
                    .frame(width: 90, alignment: .leading)

                if let rating = book.rating {
                    StarRating(rating: rating, size: 10)
                }
            }
        }
    }
}
