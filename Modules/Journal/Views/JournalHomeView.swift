import SwiftUI
import SwiftData

struct JournalHomeView: View {
    @State private var vm = JournalViewModel()
    @Environment(\.modelContext) private var context
    @Environment(AppState.self) private var appState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {
                    statsRow
                    todayCard
                    recentEntries
                    Spacer(minLength: 90)
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.top, ChronicleSpacing.m)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Journal")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        vm.openEditor()
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(ChronicleColors.journal)
                    }
                }
            }
            .sheet(isPresented: $vm.showEditor, onDismiss: { vm.load(context: context) }) {
                JournalEditorView(vm: vm)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(ChronicleSpacing.largeRadius)
            }
            .onAppear { vm.load(context: context) }
            .task(id: appState.journalEditorRequested) {
                guard appState.journalEditorRequested else { return }
                appState.journalEditorRequested = false
                vm.load(context: context)
                vm.openEditor(entry: vm.todayEntry)
            }
        }
    }

    // MARK: - Stats
    private var statsRow: some View {
        HStack(spacing: ChronicleSpacing.m) {
            journalStat(icon: "pencil.and.outline", value: "\(vm.totalEntries)",           label: "Entries")
            journalStat(icon: "flame.fill",          value: "\(vm.longestStreak)",           label: "Best Streak")
            journalStat(icon: "text.alignleft",      value: "\(vm.thisMonthWordCount)",      label: "Words (month)")
        }
    }

    private func journalStat(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(ChronicleColors.journal)
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit())
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }

    // MARK: - Today card
    @ViewBuilder
    private var todayCard: some View {
        if let entry = vm.todayEntry {
            // Show today's entry
            Button {
                vm.openEditor(entry: entry)
            } label: {
                ChronicleCard(moduleColor: ChronicleColors.journal) {
                    VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                        HStack {
                            Label("Today", systemImage: "calendar")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(ChronicleColors.journal)

                            Spacer()

                            if let mood = entry.moodType {
                                Text("\(mood.emoji) \(mood.label)")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(mood.color)
                            }
                        }

                        if let title = entry.title {
                            Text(title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.primary)
                        }

                        Text(entry.preview)
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                            .lineLimit(3)
                            .lineSpacing(2)

                        HStack {
                            Text(entry.date.timeLabel)
                                .font(.system(size: 11))
                                .foregroundStyle(.tertiary)
                            Spacer()
                            Label("\(entry.wordCount) words", systemImage: "text.alignleft")
                                .font(.system(size: 11))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
            .buttonStyle(.plain)
        } else {
            // Prompt to write
            Button {
                vm.openEditor()
            } label: {
                ChronicleCard(moduleColor: ChronicleColors.journal) {
                    HStack(spacing: ChronicleSpacing.m) {
                        ZStack {
                            Circle()
                                .fill(ChronicleColors.journal.opacity(0.1))
                                .frame(width: 48, height: 48)
                            Image(systemName: "pencil.and.outline")
                                .font(.system(size: 20))
                                .foregroundStyle(ChronicleColors.journal)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Write today's entry")
                                .font(.system(size: 15, weight: .semibold))
                            Text("How was your day?")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Recent entries
    @ViewBuilder
    private var recentEntries: some View {
        if vm.entries.count > (vm.todayEntry != nil ? 1 : 0) {
            VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                Text("Recent Entries").sectionHeader()

                let shown = vm.entries.filter { vm.todayEntry == nil || !$0.date.isToday }
                ForEach(shown.prefix(10)) { entry in
                    JournalEntryCard(entry: entry) {
                        vm.openEditor(entry: entry)
                    }
                    .slideIn()
                }
            }
        } else if vm.entries.isEmpty {
            EmptyStateView.journal { vm.openEditor() }
        }
    }
}

// MARK: - Entry Card
private struct JournalEntryCard: View {
    let entry: JournalEntry
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.date.relativeLabel)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.primary)
                        Text(entry.date.timeLabel)
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }

                    Spacer()

                    if let mood = entry.moodType {
                        Text(mood.emoji)
                            .font(.system(size: 20))
                    }
                }

                if let title = entry.title {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                }

                Text(entry.preview)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .lineSpacing(2)

                HStack {
                    Label("\(entry.wordCount) words", systemImage: "text.alignleft")
                        .font(.system(size: 11))
                        .foregroundStyle(.quaternary)
                    if let loc = entry.locationName {
                        Text("· \(loc)")
                            .font(.system(size: 11))
                            .foregroundStyle(.quaternary)
                    }
                }
            }
            .padding(ChronicleSpacing.cardPadding)
            .background(Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Journal Editor
struct JournalEditorView: View {
    @Bindable var vm: JournalViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @FocusState private var contentFocused: Bool
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl) {

                    // Mood selector
                    VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                        Text("Mood").sectionHeader()
                        HStack(spacing: ChronicleSpacing.m) {
                            ForEach(MoodType.allCases) { mood in
                                Button {
                                    ChronicleAnimations.selection()
                                    withAnimation(ChronicleAnimations.springBouncy) {
                                        vm.editorMood = vm.editorMood == mood ? nil : mood
                                    }
                                } label: {
                                    VStack(spacing: 4) {
                                        Text(mood.emoji)
                                            .font(.system(size: 28))
                                            .scaleEffect(vm.editorMood == mood ? 1.2 : 1)

                                        Text(mood.label)
                                            .font(.system(size: 9, weight: .medium))
                                            .foregroundStyle(vm.editorMood == mood ? AnyShapeStyle(mood.color) : AnyShapeStyle(.tertiary))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, ChronicleSpacing.s)
                                    .background {
                                        if vm.editorMood == mood {
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(mood.color.opacity(0.1))
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                                .animation(ChronicleAnimations.springBouncy, value: vm.editorMood)
                            }
                        }
                    }

                    // Title (optional)
                    TextField("Title (optional)", text: $vm.editorTitle)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .padding(.bottom, ChronicleSpacing.xs)

                    Divider()

                    // Content
                    ZStack(alignment: .topLeading) {
                        if vm.editorContent.isEmpty {
                            Text("What's on your mind today?")
                                .font(.system(size: 16))
                                .foregroundStyle(.tertiary)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $vm.editorContent)
                            .font(.system(size: 16))
                            .lineSpacing(4)
                            .focused($contentFocused)
                            .frame(minHeight: 200)
                            .scrollContentBackground(.hidden)
                    }

                    // Word count
                    HStack {
                        Spacer()
                        Text("\(vm.editorContent.wordCount) words")
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(.quaternary)
                    }

                    // Location
                    HStack {
                        Image(systemName: "mappin.and.ellipse")
                            .foregroundStyle(.secondary)
                        TextField("Location (optional)", text: $vm.editorLocation)
                            .font(.system(size: 14))
                    }
                    .padding(ChronicleSpacing.m)
                    .background(Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    Toggle(isOn: $vm.editorIsPrivate) {
                        Label("Private", systemImage: vm.editorIsPrivate ? "lock.fill" : "lock.open")
                            .font(.system(size: 14))
                    }
                    .tint(ChronicleColors.journal)

                    if let entry = vm.editingEntry {
                        Button("Delete Entry", role: .destructive) { confirmDelete = true }
                            .confirmationDialog("Delete this entry?", isPresented: $confirmDelete, titleVisibility: .visible) {
                                Button("Delete", role: .destructive) {
                                    vm.clearEditor()
                                    try? vm.delete(entry, context: context)
                                    dismiss()
                                }
                            }
                    }
                }
                .padding(ChronicleSpacing.pageHorizontal)
                .padding(.bottom, ChronicleSpacing.xl4)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(vm.editingEntry == nil ? "New Entry" : "Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        vm.clearEditor()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        try? vm.saveEntry(context: context)
                        dismiss()
                    }
                    .disabled(vm.editorContent.isBlank)
                    .fontWeight(.semibold)
                    .foregroundStyle(ChronicleColors.journal)
                }
            }
        }
        .onAppear { contentFocused = true }
    }
}
