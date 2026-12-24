import SwiftUI
import SwiftData

struct BookDetailView: View {
    @State private var vm: BookDetailViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    init(book: Book) {
        _vm = State(initialValue: BookDetailViewModel(book: book))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                heroSection
                    .padding(.bottom, ChronicleSpacing.xl2)

                VStack(spacing: ChronicleSpacing.xl2) {
                    progressSection
                    statsRow
                    actionButtons
                    sessionsSection
                    notesSection
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.bottom, 90)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu {
                Button("Rate", systemImage: "star") {
                    vm.pendingRating = vm.book.rating ?? 0
                    vm.showRatingSheet = true
                }
                Button("Remove from Library", systemImage: "trash", role: .destructive) { confirmDelete = true }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
        .confirmationDialog("Remove this book?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                dismiss()
                try? vm.delete(context: context)
            }
        } message: {
            Text("Its reading sessions and notes will be deleted too.")
        }
        .sheet(isPresented: $vm.showSessionSheet) { logSessionSheet }
        .sheet(isPresented: $vm.showNoteSheet)    { addNoteSheet }
        .sheet(isPresented: $vm.showRatingSheet)  { ratingSheet }
    }

    // MARK: - Hero
    private var heroSection: some View {
        ZStack(alignment: .bottom) {
            // Blurred poster background
            AsyncImage(url: URL(string: vm.book.coverURL ?? "")) { img in
                img.resizable().scaledToFill()
            } placeholder: { Color(ChronicleColors.books.opacity(0.3)) }
            .frame(maxWidth: .infinity)
            .frame(height: 280)
            .clipped()
            .overlay(.ultraThinMaterial)

            // Book cover + info
            HStack(spacing: ChronicleSpacing.xl) {
                // Cover
                AsyncImage(url: URL(string: vm.book.coverURL ?? "")) { phase in
                    switch phase {
                    case .success(let img):
                        img.resizable().scaledToFill()
                    default:
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(ChronicleColors.books.opacity(0.2))
                    }
                }
                .frame(width: 90, height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: .black.opacity(0.3), radius: 12, y: 6)

                // Info
                VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                    Text(vm.book.title)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .lineLimit(3)

                    Text(vm.book.authorDisplay)
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.secondary)

                    // Status chip
                    Menu {
                        ForEach(ReadingStatus.allCases) { status in
                            Button(status.label, systemImage: status.icon) {
                                ChronicleAnimations.impact()
                                try? vm.setStatus(status, context: context)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: vm.book.readingStatus.icon)
                            Text(vm.book.readingStatus.label)
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(vm.book.readingStatus.color)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(vm.book.readingStatus.color.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    // Star rating
                    if let rating = vm.book.rating {
                        StarRating(rating: rating, size: 14)
                    }
                }

                Spacer()
            }
            .padding(ChronicleSpacing.pageHorizontal)
            .padding(.bottom, ChronicleSpacing.xl)
        }
        // Light text on a dark blur stays readable over any cover.
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
    }

    // MARK: - Progress
    @ViewBuilder
    private var progressSection: some View {
        if vm.book.pageCount != nil {
            ChronicleCard(moduleColor: ChronicleColors.books) {
                VStack(spacing: ChronicleSpacing.m) {
                    HStack {
                        Text("Reading Progress")
                            .font(.system(size: 15, weight: .semibold))
                        Spacer()
                        Text("\(vm.progressPercent)%")
                            .font(.system(size: 15, weight: .bold).monospacedDigit())
                            .foregroundStyle(ChronicleColors.books)
                    }

                    // Progress bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(ChronicleColors.books.opacity(0.1))
                            Capsule()
                                .fill(LinearGradient(
                                    colors: [ChronicleColors.books, ChronicleColors.books.opacity(0.6)],
                                    startPoint: .leading, endPoint: .trailing
                                ))
                                .frame(width: geo.size.width * vm.book.progressFraction)
                                .animation(ChronicleAnimations.springLarge, value: vm.book.progressFraction)
                        }
                    }
                    .frame(height: 8)

                    HStack {
                        Label("Page \(vm.book.currentPage)", systemImage: "bookmark.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                        Spacer()
                        if let remaining = vm.remainingPages {
                            Text("\(remaining) pages left")
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(.tertiary)
                        }
                    }

                    if let hours = vm.estimatedHoursLeft {
                        Text("~\(String(format: "%.1f", hours)) hrs at your pace")
                            .font(.system(size: 12))
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
    }

    // MARK: - Stats
    private var statsRow: some View {
        HStack(spacing: ChronicleSpacing.m) {
            miniStat(
                icon: "book",
                value: "\(vm.sessions.count)",
                label: "Sessions",
                color: ChronicleColors.books
            )
            miniStat(
                icon: "doc.plaintext",
                value: "\(vm.book.totalPagesRead)",
                label: "Pages Read",
                color: ChronicleColors.books
            )
            miniStat(
                icon: "clock",
                value: formatDuration(vm.totalReadingTime),
                label: "Total Time",
                color: ChronicleColors.books
            )
        }
    }

    private func miniStat(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded).monospacedDigit())
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }

    // MARK: - Action buttons
    private var actionButtons: some View {
        HStack(spacing: ChronicleSpacing.m) {
            Button {
                ChronicleAnimations.impact()
                vm.openSessionSheet()
            } label: {
                Label("Log Pages", systemImage: "plus.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(ChronicleColors.books, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(ScaleButtonStyle())

            Button {
                ChronicleAnimations.impact(.light)
                vm.showNoteSheet = true
            } label: {
                Label("Add Note", systemImage: "note.text.badge.plus")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ChronicleColors.books)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(ChronicleColors.books.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(ScaleButtonStyle())
        }
    }

    // MARK: - Sessions section
    @ViewBuilder
    private var sessionsSection: some View {
        if !vm.sessions.isEmpty {
            VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                Text("Reading Sessions").sectionHeader()

                ForEach(vm.sessions.prefix(5)) { session in
                    SessionRow(session: session)
                }
            }
        }
    }

    // MARK: - Notes section
    @ViewBuilder
    private var notesSection: some View {
        if !vm.notes.isEmpty {
            VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                Text("Notes & Quotes").sectionHeader()

                ForEach(vm.notes.prefix(10)) { note in
                    NoteRow(note: note)
                }
            }
        }
    }

    // MARK: - Log session sheet
    private var logSessionSheet: some View {
        NavigationStack {
            Form {
                Section("Pages") {
                    HStack {
                        TextField("Start page", text: $vm.sessionStartPage)
                            .keyboardType(.numberPad)
                        Text("→")
                            .foregroundStyle(.secondary)
                        TextField("End page", text: $vm.sessionEndPage)
                            .keyboardType(.numberPad)
                    }

                    if vm.isSessionValid,
                       let s = Int(vm.sessionStartPage),
                       let e = Int(vm.sessionEndPage) {
                        Label("\(e - s) pages · \(vm.averageReadingSpeed > 0 ? String(format: "~%.0f min", Double(e-s) / vm.averageReadingSpeed) : "")", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.system(size: 13))
                    }
                }

                Section("Time (optional)") {
                    TextField("Minutes", text: $vm.sessionMinutes)
                        .keyboardType(.numberPad)
                }

                Section("Notes (optional)") {
                    TextEditor(text: $vm.sessionNotes)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle("Log Reading Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { vm.showSessionSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        try? vm.logSession(context: context)
                        vm.showSessionSheet = false
                    }
                    .disabled(!vm.isSessionValid)
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Add note sheet
    private var addNoteSheet: some View {
        NavigationStack {
            Form {
                Section("Type") {
                    Picker("Type", selection: $vm.noteType) {
                        ForEach(NoteType.allCases) { t in
                            Label(t.label, systemImage: t.icon).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Content") {
                    TextEditor(text: $vm.noteContent)
                        .frame(minHeight: 120)
                    TextField("Page (optional)", text: $vm.notePage)
                        .keyboardType(.numberPad)
                }
            }
            .navigationTitle("Add \(vm.noteType.label)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { vm.showNoteSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        try? vm.addNote(context: context)
                        vm.showNoteSheet = false
                    }
                    .disabled(!vm.isNoteValid)
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Rating sheet
    private var ratingSheet: some View {
        NavigationStack {
            VStack(spacing: ChronicleSpacing.xl3) {
                Spacer()

                Text("Rate this book")
                    .font(.system(size: 24, weight: .bold, design: .rounded))

                // Interactive star rating
                InteractiveStarRating(rating: $vm.pendingRating)

                Text(ratingLabel(vm.pendingRating))
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.secondary)
                    .animation(ChronicleAnimations.easeStandard, value: vm.pendingRating)

                Spacer()

                PrimaryButton("Save Rating") {
                    try? vm.submitRating(context: context)
                    vm.showRatingSheet = false
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { vm.showRatingSheet = false }
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func ratingLabel(_ r: Double) -> String {
        switch r {
        case 4.5...: return "Masterpiece"
        case 4.0...: return "Loved it"
        case 3.0...: return "It was good"
        case 2.0...: return "It was okay"
        case 1.0...: return "Didn't enjoy it"
        default:     return "Tap to rate"
        }
    }

    private func formatDuration(_ t: TimeInterval) -> String {
        let h = Int(t) / 3600
        let m = Int(t) / 60 % 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }
}

// MARK: - Star Rating Display
struct StarRating: View {
    let rating: Double
    var size: CGFloat = 16

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: starIcon(for: star))
                    .font(.system(size: size))
                    .foregroundStyle(.yellow)
            }
        }
    }

    private func starIcon(for star: Int) -> String {
        let s = Double(star)
        if rating >= s         { return "star.fill" }
        if rating >= s - 0.5   { return "star.leadinghalf.filled" }
        return "star"
    }
}

// MARK: - Interactive Star Rating
struct InteractiveStarRating: View {
    @Binding var rating: Double
    var maxRating: Int = 5

    var body: some View {
        HStack(spacing: ChronicleSpacing.s) {
            ForEach(1...maxRating, id: \.self) { star in
                Image(systemName: rating >= Double(star) ? "star.fill" : "star")
                    .font(.system(size: 44))
                    .foregroundStyle(.yellow)
                    .onTapGesture {
                        ChronicleAnimations.selection()
                        withAnimation(ChronicleAnimations.springBouncy) {
                            rating = Double(star)
                        }
                    }
                    .scaleEffect(rating >= Double(star) ? 1.1 : 1)
                    .animation(ChronicleAnimations.springBouncy, value: rating)
            }
        }
    }
}

// MARK: - Session Row
struct SessionRow: View {
    let session: ReadingSession

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.startedAt.relativeLabel)
                    .font(.system(size: 14, weight: .medium))
                if let dur = session.duration {
                    Text(formatDuration(dur))
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("+\(session.pagesRead) pages")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ChronicleColors.books)
                Text("pp. \(session.startPage)–\(session.endPage)")
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func formatDuration(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        return m < 60 ? "\(m) min" : "\(m/60)h \(m%60)m"
    }
}

// MARK: - Note Row
struct NoteRow: View {
    let note: BookNote

    var body: some View {
        HStack(alignment: .top, spacing: ChronicleSpacing.m) {
            Image(systemName: note.noteType.icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(ChronicleColors.books)
                .frame(width: 20)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                if note.noteType == .quote {
                    Text("“\(note.content)”")
                        .font(.system(size: 14, design: .serif).italic())
                        .foregroundStyle(.primary)
                } else {
                    Text(note.content)
                        .font(.system(size: 14))
                }

                HStack(spacing: ChronicleSpacing.xs) {
                    Text(note.noteType.label)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(ChronicleColors.books)

                    if let page = note.page {
                        Text("· p.\(page)")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
        .padding(ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
