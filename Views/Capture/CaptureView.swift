import SwiftUI
import SwiftData

// MARK: - Capture Sheet (FAB)
/// Context-aware quick-capture sheet — all 7 modules, zero stubs.
struct CaptureSheetView: View {

    @Environment(\.dismiss)   private var dismiss
    @Environment(AppState.self) private var appState
    @State private var selected: CaptureOption? = nil

    let options: [CaptureOption] = [
        CaptureOption(id: "book",   icon: "book.fill",           label: "Add Book",      color: ChronicleColors.books),
        CaptureOption(id: "watch",  icon: "film.fill",           label: "Log Media",     color: ChronicleColors.entertainment),
        CaptureOption(id: "journal",icon: "pencil.and.outline",  label: "Journal Entry", color: ChronicleColors.journal),
        CaptureOption(id: "habit",  icon: "flame.fill",          label: "Log Habit",     color: ChronicleColors.habits),
        CaptureOption(id: "goal",   icon: "target",              label: "New Goal",      color: ChronicleColors.goals),
        CaptureOption(id: "focus",  icon: "timer",               label: "Start Focus",   color: ChronicleColors.focus),
        CaptureOption(id: "note",   icon: "lightbulb.fill",      label: "Capture Idea",  color: ChronicleColors.brain),
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: ChronicleSpacing.xl2) {
                // Drag indicator
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(uiColor: .systemFill))
                    .frame(width: 36, height: 5)
                    .padding(.top, ChronicleSpacing.m)

                VStack(alignment: .leading, spacing: ChronicleSpacing.xs) {
                    Text("Capture")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("What would you like to add?")
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                    spacing: ChronicleSpacing.m
                ) {
                    ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                        CaptureOptionCard(option: option)
                            .onTapWithHaptic(style: .medium) {
                                withAnimation(ChronicleAnimations.spring) { selected = option }
                            }
                            .slideIn(delay: Double(index) * 0.04)
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                Spacer()
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        }
        .sheet(item: $selected) { option in
            CaptureDetailSheet(option: option) { dismiss() }
        }
    }
}

// MARK: - Option card
private struct CaptureOptionCard: View {
    let option: CaptureOption

    var body: some View {
        VStack(spacing: ChronicleSpacing.s) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(option.color.opacity(0.12))
                    .frame(width: 56, height: 56)
                Image(systemName: option.icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(option.color)
            }
            Text(option.label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Detail sheet router
private struct CaptureDetailSheet: View {
    let option: CaptureOption
    let onDismiss: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                switch option.id {
                case "book":    QuickBookCapture()
                case "watch":   QuickMediaCapture()
                case "journal": QuickJournalCapture()
                case "habit":   QuickHabitCapture()
                case "goal":    QuickGoalCapture()
                case "focus":   QuickFocusCapture()
                case "note":    QuickBrainCapture()
                default:        EmptyView()
                }
            }
            .navigationTitle(option.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss(); onDismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(ChronicleSpacing.largeRadius)
    }
}

// ─────────────────────────────────────────────
// MARK: - 1. Quick Book Capture
// ─────────────────────────────────────────────
struct QuickBookCapture: View {
    @State private var vm        = BookSearchViewModel()
    @State private var booksVM   = BooksViewModel()
    @State private var addedIDs: Set<String> = []
    @State private var showScanner = false
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Title, author or ISBN…", text: $vm.query)
                    .autocorrectionDisabled()
                    .onChange(of: vm.query) { vm.onQueryChange() }
                if !vm.query.isEmpty {
                    Button { vm.query = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                }
                Button {
                    showScanner = true
                } label: {
                    Image(systemName: "barcode.viewfinder")
                        .foregroundStyle(ChronicleColors.books)
                }
            }
            .padding(ChronicleSpacing.m)
            .background(Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            .padding(.top, ChronicleSpacing.m)

            // Results
            if vm.isSearching && vm.results.isEmpty {
                Spacer()
                ProgressView().tint(ChronicleColors.books)
                Spacer()
            } else if vm.results.isEmpty && vm.hasSearched {
                Spacer()
                Text("No results for “\(vm.query)”")
                    .foregroundStyle(.secondary)
                    .font(ChronicleTypography.subheadline)
                Spacer()
            } else if vm.results.isEmpty {
                Spacer()
                VStack(spacing: ChronicleSpacing.m) {
                    Image(systemName: "book.closed")
                        .font(.system(size: 40, weight: .light))
                        .foregroundStyle(ChronicleColors.books)
                    Text("Search for a book to add")
                        .foregroundStyle(.secondary)
                        .font(ChronicleTypography.subheadline)
                }
                Spacer()
            } else {
                List {
                    ForEach(vm.results) { item in
                        BookSearchResultRow(
                            item: item,
                            isAdded: addedIDs.contains(item.id)
                        ) {
                            let book = item.toBook()
                            try? booksVM.save(book, context: context)
                            addedIDs.insert(item.id)
                            ChronicleAnimations.notification(.success)
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        .onAppear {
                            if item.id == vm.results.last?.id {
                                Task { await vm.loadMore() }
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .fullScreenCover(isPresented: $showScanner) {
            ISBNScannerView { isbn in
                vm.query = isbn
                vm.onQueryChange()
            }
        }
    }
}

// ─────────────────────────────────────────────
// MARK: - 2. Quick Media Capture
// ─────────────────────────────────────────────
struct QuickMediaCapture: View {
    @State private var vm    = MediaSearchViewModel()
    @State private var entVM = EntertainmentViewModel()
    @State private var addedMovieIDs: Set<Int>    = []
    @State private var addedShowIDs:  Set<Int>    = []
    @State private var addedAnimeIDs: Set<Int>    = []
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    private var hasResults: Bool {
        !vm.movieResults.isEmpty || !vm.showResults.isEmpty || !vm.animeResults.isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            // Type selector
            HStack(spacing: ChronicleSpacing.s) {
                ForEach(MediaSearchViewModel.MediaSearchType.allCases) { type in
                    Button {
                        ChronicleAnimations.selection()
                        vm.activeType = type
                        if !vm.query.isBlank { Task { await vm.search() } }
                    } label: {
                        Text(type.rawValue)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(vm.activeType == type ? Color.white : Color.secondary)
                            .padding(.horizontal, ChronicleSpacing.m)
                            .padding(.vertical, ChronicleSpacing.s)
                            .background(vm.activeType == type
                                ? ChronicleColors.entertainment
                                : Color(uiColor: .systemFill),
                                in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .animation(ChronicleAnimations.spring, value: vm.activeType)
                }
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            .padding(.top, ChronicleSpacing.m)

            // Search bar
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search \(vm.activeType.rawValue.lowercased())…", text: $vm.query)
                    .autocorrectionDisabled()
                    .onChange(of: vm.query) { vm.onQueryChange() }
                if !vm.query.isEmpty {
                    Button { vm.query = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                }
            }
            .padding(ChronicleSpacing.m)
            .background(Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            .padding(.top, ChronicleSpacing.s)

            // Results
            if vm.isSearching {
                Spacer(); ProgressView().tint(ChronicleColors.entertainment); Spacer()
            } else if !hasResults && vm.hasSearched {
                Spacer()
                Text("No results for “\(vm.query)”").foregroundStyle(.secondary).font(ChronicleTypography.subheadline)
                Spacer()
            } else if !hasResults {
                Spacer()
                VStack(spacing: ChronicleSpacing.m) {
                    Image(systemName: "film").font(.system(size: 40, weight: .light))
                        .foregroundStyle(ChronicleColors.entertainment)
                    Text("Search movies, shows or anime")
                        .foregroundStyle(.secondary).font(ChronicleTypography.subheadline)
                }
                Spacer()
            } else {
                List {
                    switch vm.activeType {
                    case .movies:
                        ForEach(vm.movieResults.prefix(20)) { movie in
                            QuickMediaRow(
                                posterPath: movie.posterPath,
                                title: movie.title,
                                subtitle: movie.releaseDate.flatMap { String($0.prefix(4)) } ?? "",
                                color: ChronicleColors.entertainment,
                                isAdded: addedMovieIDs.contains(movie.id)
                            ) {
                                try? entVM.save(movie.toMediaItem(), context: context)
                                addedMovieIDs.insert(movie.id)
                            }
                        }
                    case .shows:
                        ForEach(vm.showResults.prefix(20)) { show in
                            QuickMediaRow(
                                posterPath: show.posterPath,
                                title: show.name,
                                subtitle: show.firstAirDate.flatMap { String($0.prefix(4)) } ?? "",
                                color: ChronicleColors.entertainment,
                                isAdded: addedShowIDs.contains(show.id)
                            ) {
                                try? entVM.save(show.toMediaItem(), context: context)
                                addedShowIDs.insert(show.id)
                            }
                        }
                    case .anime:
                        ForEach(vm.animeResults.prefix(20)) { anime in
                            QuickMediaRow(
                                posterPath: nil,
                                posterFullURL: anime.coverImage?.large,
                                title: anime.title.english ?? anime.title.romaji ?? "Unknown",
                                subtitle: anime.startDate?.year.map { String($0) } ?? "",
                                color: ChronicleColors.entertainment,
                                isAdded: addedAnimeIDs.contains(anime.id)
                            ) {
                                try? entVM.save(anime.toMediaItem(), context: context)
                                addedAnimeIDs.insert(anime.id)
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
    }
}

private struct QuickMediaRow: View {
    let posterPath: String?
    var posterFullURL: String? = nil
    let title: String
    let subtitle: String
    let color: Color
    let isAdded: Bool
    let onAdd: () -> Void

    private var imageURL: URL? {
        if let full = posterFullURL { return URL(string: full) }
        if let path = posterPath {
            return URL(string: "https://image.tmdb.org/t/p/w92\(path)")
        }
        return nil
    }

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            AsyncImage(url: imageURL) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                RoundedRectangle(cornerRadius: 6).fill(color.opacity(0.1))
                    .overlay(Image(systemName: "film").foregroundStyle(color))
            }
            .frame(width: 42, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 14, weight: .semibold)).lineLimit(2)
                if !subtitle.isEmpty {
                    Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button(action: onAdd) {
                Image(systemName: isAdded ? "checkmark.circle.fill" : "plus.circle.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(isAdded ? .green : color)
                    .scaleEffect(isAdded ? 1.1 : 1)
                    .animation(ChronicleAnimations.springBouncy, value: isAdded)
            }
            .buttonStyle(.plain)
            .disabled(isAdded)
        }
        .padding(.vertical, ChronicleSpacing.s)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}

// ─────────────────────────────────────────────
// MARK: - 3. Quick Journal Capture
// ─────────────────────────────────────────────
struct QuickJournalCapture: View {
    @State private var content = ""
    @State private var mood: MoodType? = nil
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: ChronicleSpacing.xl2) {
                // Mood
                VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                    Text("How are you feeling?").sectionHeader()
                    HStack(spacing: ChronicleSpacing.s) {
                        ForEach(MoodType.allCases) { m in
                            Button {
                                ChronicleAnimations.selection()
                                withAnimation(ChronicleAnimations.spring) {
                                    mood = mood == m ? nil : m
                                }
                            } label: {
                                VStack(spacing: ChronicleSpacing.xs) {
                                    Text(m.emoji).font(.title2)
                                    Text(m.label)
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(mood == m ? m.color : Color.secondary)
                                }
                                .padding(.vertical, ChronicleSpacing.s)
                                .frame(maxWidth: .infinity)
                                .background {
                                    if mood == m {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(m.color.opacity(0.12))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(m.color.opacity(0.4), lineWidth: 1)
                                            )
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Text
                VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                    Text("Write something…").sectionHeader()
                    TextEditor(text: $content)
                        .frame(minHeight: 130)
                        .padding(ChronicleSpacing.m)
                        .background(Color(uiColor: .secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .font(ChronicleTypography.body)
                }

                PrimaryButton("Save Entry") {
                    let entry = JournalEntry(date: .now, content: content)
                    entry.moodType = mood
                    if let m = mood { entry.moodIntensity = m.intensity }
                    context.insert(entry)
                    try? context.save()
                    DailyQuestService.shared.trackProgress(type: "journal_entry", context: context)
                    ChronicleAnimations.notification(.success)
                    dismiss()
                }
                .disabled(content.isBlank)
            }
            .padding(ChronicleSpacing.pageHorizontal)
            .padding(.bottom, ChronicleSpacing.xl4)
        }
    }
}

// ─────────────────────────────────────────────
// MARK: - 4. Quick Habit Capture (Log today)
// ─────────────────────────────────────────────
struct QuickHabitCapture: View {
    @Query(sort: \Habit.order) private var habits: [Habit]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss
    @State private var vm = HabitsViewModel()

    var body: some View {
        Group {
            if habits.filter({ !$0.isArchived }).isEmpty {
                EmptyStateView.habits { dismiss() }.padding()
            } else {
                List(habits.filter { !$0.isArchived }) { habit in
                    HabitQuickRow(habit: habit, vm: vm)
                }
                .listStyle(.insetGrouped)
            }
        }
        .onAppear { vm.load(context: context) }
    }
}

private struct HabitQuickRow: View {
    let habit: Habit
    let vm: HabitsViewModel
    @Environment(\.modelContext) private var context
    @State private var done = false

    var body: some View {
        HStack {
            Image(systemName: habit.icon)
                .foregroundStyle(Color(hex: habit.colorHex))
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name).font(.system(size: 15, weight: .medium))
                if habit.streak > 0 {
                    Text("\(habit.streak)-day streak")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                guard !done else { return }
                ChronicleAnimations.impact(.medium)
                withAnimation(ChronicleAnimations.springBouncy) { done = true }
                try? vm.toggleToday(habit, context: context)
            } label: {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundStyle(done ? Color(hex: habit.colorHex) : Color(uiColor: .systemGray3))
                    .scaleEffect(done ? 1.15 : 1)
                    .animation(ChronicleAnimations.springBouncy, value: done)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, ChronicleSpacing.xs)
        .onAppear { done = habit.isCompletedToday }
    }
}

// ─────────────────────────────────────────────
// MARK: - 5. Quick Goal Capture
// ─────────────────────────────────────────────
struct QuickGoalCapture: View {
    @State private var vm = GoalsViewModel()
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss
    @Environment(AppState.self)  private var appState

    var body: some View {
        Form {
            Section {
                TextField("Goal title", text: $vm.formTitle)
                    .font(.system(size: 16))
                TextField("Description (optional)", text: $vm.formDesc, axis: .vertical)
                    .lineLimit(3...)
                    .font(.system(size: 14))
            } header: {
                Text("What do you want to achieve?")
            }

            Section("Category") {
                Picker("Category", selection: $vm.formCategory) {
                    ForEach(GoalsViewModel.categories, id: \.self) { cat in
                        Text(cat).tag(cat)
                    }
                }
                .pickerStyle(.menu)
            }

            Section("Deadline (Optional)") {
                Toggle("Set a deadline", isOn: Binding(
                    get: { vm.formDeadline != nil },
                    set: { vm.formDeadline = $0 ? Calendar.current.date(byAdding: .month, value: 1, to: .now) : nil }
                ))
                if vm.formDeadline != nil {
                    DatePicker("Deadline",
                               selection: Binding(
                                get: { vm.formDeadline ?? .now },
                                set: { vm.formDeadline = $0 }),
                               displayedComponents: .date)
                    .datePickerStyle(.compact)
                }
            }

            Section("Icon") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ChronicleSpacing.s) {
                        ForEach(GoalsViewModel.icons, id: \.self) { icon in
                            Button {
                                ChronicleAnimations.selection()
                                vm.formIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.system(size: 20))
                                    .foregroundStyle(vm.formIcon == icon ? appState.accentColor : Color.secondary)
                                    .frame(width: 40, height: 40)
                                    .background(vm.formIcon == icon
                                        ? appState.accentColor.opacity(0.12)
                                        : Color(uiColor: .systemFill),
                                        in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, ChronicleSpacing.xs)
                }
            }

            Section {
                Button {
                    try? vm.createGoal(context: context)
                    dismiss()
                } label: {
                    HStack {
                        Spacer()
                        Label("Create Goal", systemImage: "target")
                            .font(.system(size: 16, weight: .semibold))
                        Spacer()
                    }
                }
                .foregroundStyle(vm.formTitle.isBlank ? Color.secondary : ChronicleColors.goals)
                .disabled(vm.formTitle.isBlank)
            }
        }
    }
}

// ─────────────────────────────────────────────
// MARK: - 6. Quick Focus Capture
// ─────────────────────────────────────────────
struct QuickFocusCapture: View {
    @State private var selectedMinutes = 25
    @State private var focusType: FocusType = .deepWork
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss)     private var dismiss

    private let durations = [15, 25, 50, 90]

    var body: some View {
        VStack(spacing: ChronicleSpacing.xl2) {
            Spacer()

            // Timer ring preview
            ZStack {
                Circle()
                    .stroke(ChronicleColors.focus.opacity(0.12), lineWidth: 8)
                    .frame(width: 140, height: 140)
                Circle()
                    .trim(from: 0, to: 1)
                    .stroke(ChronicleColors.focus, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 140, height: 140)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 2) {
                    Text("\(selectedMinutes)")
                        .font(.system(size: 44, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(ChronicleColors.focus)
                        .contentTransition(.numericText())
                        .animation(ChronicleAnimations.spring, value: selectedMinutes)
                    Text("min")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }

            // Duration chips
            HStack(spacing: ChronicleSpacing.s) {
                ForEach(durations, id: \.self) { min in
                    Button {
                        ChronicleAnimations.selection()
                        withAnimation(ChronicleAnimations.spring) { selectedMinutes = min }
                    } label: {
                        Text("\(min)m")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(selectedMinutes == min ? Color.white : Color.secondary)
                            .padding(.horizontal, ChronicleSpacing.l)
                            .padding(.vertical, ChronicleSpacing.s)
                            .background(selectedMinutes == min
                                ? ChronicleColors.focus
                                : Color(uiColor: .systemFill),
                                in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            // Focus type
            VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                Text("Mode").sectionHeader()
                    .frame(maxWidth: .infinity, alignment: .leading)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: ChronicleSpacing.s) {
                    ForEach(FocusType.allCases) { type in
                        Button {
                            ChronicleAnimations.selection()
                            focusType = type
                        } label: {
                            HStack(spacing: ChronicleSpacing.s) {
                                Image(systemName: type.icon)
                                    .font(.system(size: 14))
                                Text(type.label)
                                    .font(.system(size: 14, weight: .medium))
                                Spacer()
                            }
                            .foregroundStyle(focusType == type ? ChronicleColors.focus : Color.secondary)
                            .padding(ChronicleSpacing.m)
                            .background(focusType == type
                                ? ChronicleColors.focus.opacity(0.1)
                                : Color(uiColor: .systemFill),
                                in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .animation(ChronicleAnimations.spring, value: focusType)
                    }
                }
            }

            Spacer()

            // Start button
            Button {
                ChronicleAnimations.notification(.success)
                // Store pending intent — FocusHomeView reads this on .onAppear
                UserDefaults.standard.set(selectedMinutes * 60, forKey: "chronicle.pendingFocusDuration")
                UserDefaults.standard.set(focusType.rawValue,   forKey: "chronicle.pendingFocusType")
                // Navigate to Library (Focus lives there as a segment)
                withAnimation(ChronicleAnimations.springLarge) {
                    appState.selectedTab = .library
                }
                dismiss()
            } label: {
                Label("Start \(selectedMinutes)-Minute Session", systemImage: "play.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, ChronicleSpacing.l)
                    .background(ChronicleColors.focus, in: Capsule())
            }
            .buttonStyle(ScaleButtonStyle())
        }
        .padding(.horizontal, ChronicleSpacing.xl2)
        .padding(.bottom, ChronicleSpacing.xl2)
    }
}

// ─────────────────────────────────────────────
// MARK: - 7. Quick Brain Capture
// ─────────────────────────────────────────────
struct QuickBrainCapture: View {
    @State private var title   = ""
    @State private var content = ""
    @State private var url     = ""
    @State private var type: BrainItemType = .idea
    @State private var tagsText = ""
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss)      private var dismiss

    var body: some View {
        Form {
            Section("Type") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ChronicleSpacing.s) {
                        ForEach(BrainItemType.allCases) { t in
                            Button {
                                ChronicleAnimations.selection()
                                type = t
                            } label: {
                                Label(t.label, systemImage: t.icon)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(type == t ? Color.white : Color.secondary)
                                    .padding(.horizontal, ChronicleSpacing.m)
                                    .padding(.vertical, ChronicleSpacing.s)
                                    .background(type == t
                                        ? ChronicleColors.brain
                                        : Color(uiColor: .systemFill),
                                        in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, ChronicleSpacing.xs)
                }
                .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 0))
            }

            Section("Content") {
                TextField("Title", text: $title)
                TextField("Details (optional)", text: $content, axis: .vertical)
                    .lineLimit(4...)
                if type == .link || type == .resource {
                    TextField("URL (optional)", text: $url)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .autocapitalization(.none)
                }
            }

            Section("Tags") {
                TextField("tag1, tag2, …", text: $tagsText)
                    .autocorrectionDisabled()
                    .autocapitalization(.none)
            }

            Section {
                Button {
                    let tags = tagsText
                        .split(separator: ",")
                        .map { $0.trimmingCharacters(in: .whitespaces) }
                        .filter { !$0.isEmpty }

                    let item = BrainItem(
                        type: type,
                        title: title,
                        content: content.isBlank ? nil : content
                    )
                    item.url  = url.isBlank ? nil : url
                    item.tags = tags
                    context.insert(item)
                    try? context.save()
                    DailyQuestService.shared.trackProgress(type: "brain_capture", context: context)
                    ChronicleAnimations.notification(.success)
                    dismiss()
                } label: {
                    HStack {
                        Spacer()
                        Label("Save to Brain", systemImage: "lightbulb.fill")
                            .font(.system(size: 16, weight: .semibold))
                        Spacer()
                    }
                }
                .foregroundStyle(title.isBlank ? Color.secondary : ChronicleColors.brain)
                .disabled(title.isBlank)
            }
        }
    }
}

// MARK: - Model
struct CaptureOption: Identifiable {
    let id: String
    let icon: String
    let label: String
    let color: Color
}
