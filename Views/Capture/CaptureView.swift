import SwiftUI
import SwiftData

// MARK: - Capture Sheet (FAB)
/// Quick capture for every module that is turned on.
struct CaptureSheetView: View {

    @Environment(\.dismiss)   private var dismiss
    @Environment(AppState.self) private var appState
    @State private var selected: CaptureOption? = nil

    private var options: [CaptureOption] {
        appState.enabledSegments.map { segment in
            CaptureOption(id: segment, icon: segment.icon, label: Self.label(for: segment), color: segment.color)
        }
    }

    private static func label(for segment: LibrarySegment) -> String {
        switch segment {
        case .books:         return "Add Book"
        case .entertainment: return "Log Media"
        case .journal:       return "Journal Entry"
        case .habits:        return "Log Habit"
        case .goals:         return "New Goal"
        case .focus:         return "Start Focus"
        case .brain:         return "Capture Idea"
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: ChronicleSpacing.xl2) {
                VStack(alignment: .leading, spacing: ChronicleSpacing.xs) {
                    Text("Capture")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("What would you like to add?")
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.top, ChronicleSpacing.xl2)

                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                    spacing: ChronicleSpacing.m
                ) {
                    ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                        Button {
                            ChronicleAnimations.impact(.medium)
                            selected = option
                        } label: {
                            CaptureOptionCard(option: option)
                        }
                            .buttonStyle(.plain)
                            .slideIn(delay: Double(index) * 0.04)
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                Spacer()
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        }
        .sheet(item: $selected, onDismiss: { dismiss() }) { option in
            CaptureDetailSheet(option: option)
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
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var journalVM = JournalViewModel()
    @State private var mediaVM   = EntertainmentViewModel()

    var body: some View {
        content
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(ChronicleSpacing.largeRadius)
    }

    // The first three reuse the module's own screens, which bring their own navigation bar.
    @ViewBuilder
    private var content: some View {
        switch option.id {
        case .books:         BookSearchView()
        case .entertainment: MediaSearchView { try? mediaVM.save($0, context: context) }
        case .journal:       JournalEditorView(vm: journalVM).onAppear { journalVM.openEditor() }
        case .habits:        framed { QuickHabitCapture() }
        case .goals:         framed { QuickGoalCapture() }
        case .focus:         framed { QuickFocusCapture() }
        case .brain:         framed { QuickBrainCapture() }
        }
    }

    private func framed<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        NavigationStack {
            content()
                .navigationTitle(option.label)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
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
                EmptyStateView.habits { vm.startAdding() }.padding()
            } else {
                List(habits.filter { !$0.isArchived }) { habit in
                    HabitQuickRow(habit: habit, vm: vm)
                }
                .listStyle(.insetGrouped)
            }
        }
        .sheet(isPresented: $vm.showAddHabit) { AddHabitSheet(vm: vm) }
        .onAppear { vm.load(context: context) }
    }
}

private struct HabitQuickRow: View {
    let habit: Habit
    let vm: HabitsViewModel
    @Environment(\.modelContext) private var context

    private var done: Bool { habit.isCompletedToday }

    var body: some View {
        HStack {
            Image(systemName: habit.icon)
                .foregroundStyle(Color(hex: habit.colorHex))
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name).font(.system(size: 15, weight: .medium))
                if habit.streak > 0 {
                    Text("\(habit.streak)-\(habit.streakUnit) streak")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                ChronicleAnimations.impact(.medium)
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
                // FocusHomeView starts the session once these sheets are gone.
                appState.focusRequest = FocusRequest(minutes: selectedMinutes, type: focusType)
                appState.openLibrary(.focus)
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
    @State private var vm = SecondBrainViewModel()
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
                                vm.formType = t
                            } label: {
                                Label(t.label, systemImage: t.icon)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(vm.formType == t ? Color.white : Color.secondary)
                                    .padding(.horizontal, ChronicleSpacing.m)
                                    .padding(.vertical, ChronicleSpacing.s)
                                    .background(vm.formType == t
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
                TextField("Title", text: $vm.formTitle)
                TextField("Details (optional)", text: $vm.formContent, axis: .vertical)
                    .lineLimit(4...)
                if vm.formType == .link || vm.formType == .resource {
                    TextField("URL (optional)", text: $vm.formURL)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .autocapitalization(.none)
                }
            }

            Section("Tags") {
                TextField("tag1, tag2, …", text: $vm.formTagsText)
                    .autocorrectionDisabled()
                    .autocapitalization(.none)
            }

            Section {
                Button {
                    try? vm.save(context: context)
                    dismiss()
                } label: {
                    HStack {
                        Spacer()
                        Label("Save to Brain", systemImage: "lightbulb.fill")
                            .font(.system(size: 16, weight: .semibold))
                        Spacer()
                    }
                }
                .foregroundStyle(vm.formTitle.isBlank ? Color.secondary : ChronicleColors.brain)
                .disabled(vm.formTitle.isBlank)
            }
        }
    }
}

// MARK: - Model
struct CaptureOption: Identifiable {
    let id: LibrarySegment
    let icon: String
    let label: String
    let color: Color
}
