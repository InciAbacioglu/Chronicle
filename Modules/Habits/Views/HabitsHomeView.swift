import SwiftUI
import SwiftData

struct HabitsHomeView: View {
    @State private var vm = HabitsViewModel()
    @Environment(\.modelContext) private var context
    @State private var habitToDelete: Habit?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {
                    todayCard
                    habitsList
                    Spacer(minLength: 90)
                }
                .padding(.top, ChronicleSpacing.m)
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Habits")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        ChronicleAnimations.impact(.light)
                        vm.startAdding()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(ChronicleColors.habits)
                    }
                }
            }
            .sheet(isPresented: $vm.showAddHabit, onDismiss: {
                vm.resetForm()
                vm.load(context: context)
            }) {
                AddHabitSheet(vm: vm)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(ChronicleSpacing.largeRadius)
            }
            .onAppear { vm.load(context: context) }
            .confirmationDialog("Delete this habit?", isPresented: Binding(
                get: { habitToDelete != nil }, set: { if !$0 { habitToDelete = nil } }
            ), titleVisibility: .visible, presenting: habitToDelete) { habit in
                Button("Delete", role: .destructive) { try? vm.delete(habit, context: context) }
            } message: { habit in
                Text("“\(habit.name)” and its history will be deleted. Archive it instead to keep the history.")
            }
        }
    }

    // MARK: - Today summary card
    private var todayCard: some View {
        ChronicleCard(moduleColor: ChronicleColors.habits) {
            VStack(spacing: ChronicleSpacing.m) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Today")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text("\(vm.todayCompleted) of \(vm.todayTotal)")
                            .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                    }

                    Spacer()

                    StatRing(progress: vm.todayProgress, lineWidth: 6, color: ChronicleColors.habits) {
                        Text("\(Int(vm.todayProgress * 100))%")
                            .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(ChronicleColors.habits)
                    }
                    .frame(width: 60, height: 60)
                }

                // Progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(ChronicleColors.habits.opacity(0.1))
                        Capsule()
                            .fill(LinearGradient(
                                colors: [ChronicleColors.habits, ChronicleColors.habits.opacity(0.6)],
                                startPoint: .leading, endPoint: .trailing
                            ))
                            .frame(width: geo.size.width * vm.todayProgress)
                            .animation(ChronicleAnimations.springLarge, value: vm.todayProgress)
                    }
                }
                .frame(height: 6)

                if vm.todayCompleted == vm.todayTotal && vm.todayTotal > 0 {
                    Label("All habits done! 🎉", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.green)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
    }

    // MARK: - Habits list
    @ViewBuilder
    private var habitsList: some View {
        if vm.activeHabits.isEmpty {
            EmptyStateView.habits { vm.startAdding() }
        } else {
            section(nil, vm.todayHabits)
            section("Not due today", vm.laterHabits)
        }
        section("Archived", vm.archivedHabits)
    }

    @ViewBuilder
    private func section(_ title: String?, _ habits: [Habit]) -> some View {
        if !habits.isEmpty {
            VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                if let title { Text(title).sectionHeader() }
                ForEach(habits.prefix(50)) { habit in
                    NavigationLink {
                        HabitDetailView(habit: habit, vm: vm)
                    } label: {
                        HabitRow(habit: habit, vm: vm)
                    }
                    .buttonStyle(.plain)
                    .contextMenu { HabitActions(habit: habit, vm: vm) { habitToDelete = habit } }
                    // The row reads as one button, so VoiceOver can't reach the check mark by itself.
                    .accessibilityAction(named: habit.isCompletedToday ? "Undo today" : "Mark as done") {
                        if !habit.isArchived { try? vm.toggleToday(habit, context: context) }
                    }
                    .opacity(habit.isArchived ? 0.6 : 1)
                    .slideIn()
                }
            }
        }
    }
}

// MARK: - Actions shared by the list and the detail screen
struct HabitActions: View {
    let habit: Habit
    let vm: HabitsViewModel
    let onDelete: () -> Void
    @Environment(\.modelContext) private var context

    var body: some View {
        Button("Edit", systemImage: "pencil") { vm.startEditing(habit) }
        if habit.isArchived {
            Button("Unarchive", systemImage: "tray.and.arrow.up") { try? vm.unarchive(habit, context: context) }
        } else {
            Button("Archive", systemImage: "archivebox") { try? vm.archive(habit, context: context) }
        }
        Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
    }
}

// MARK: - Habit Row
struct HabitRow: View {
    let habit: Habit
    let vm: HabitsViewModel
    @Environment(\.modelContext) private var context
    @State private var bouncing = false

    private var color: Color { Color(hex: habit.colorHex) }

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(color.opacity(0.12))
                    .frame(width: 44, height: 44)

                Image(systemName: habit.icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(color)
            }

            // Name + streak
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)

                HStack(spacing: ChronicleSpacing.xs) {
                    if habit.streak > 0 {
                        Label("\(habit.streak) \(habit.streakUnit)\(habit.streak == 1 ? "" : "s")", systemImage: "flame.fill")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.orange)
                    } else {
                        Text("No streak yet")
                            .font(.system(size: 12))
                            .foregroundStyle(.tertiary)
                    }

                    if let category = habit.category {
                        Text("· \(category)")
                            .font(.system(size: 12))
                            .foregroundStyle(.quaternary)
                    }
                }
            }

            Spacer()

            // Check button
            if !habit.isArchived {
                CheckButton(
                    isChecked: habit.isCompletedToday,
                    color: color
                ) {
                    withAnimation(ChronicleAnimations.springBouncy) { bouncing = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { bouncing = false }
                    try? vm.toggleToday(habit, context: context)
                }
                .scaleEffect(bouncing ? 1.2 : 1)
                .accessibilityLabel(habit.isCompletedToday ? "\(habit.name), done" : "Mark \(habit.name) done")
            }
        }
        .padding(ChronicleSpacing.m)
        .background(
            RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous)
                        .fill(habit.isCompletedToday ? color.opacity(0.05) : .clear)
                )
        )
    }
}

// MARK: - Check Button
private struct CheckButton: View {
    let isChecked: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: {
            ChronicleAnimations.impact(isChecked ? .light : .medium)
            action()
        }) {
            ZStack {
                Circle()
                    .fill(isChecked ? color : color.opacity(0.1))
                    .frame(width: 36, height: 36)

                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(isChecked ? .white : color.opacity(0.4))
                    .scaleEffect(isChecked ? 1 : 0.7)
                    .opacity(isChecked ? 1 : 0.5)
            }
        }
        .buttonStyle(.plain)
        .animation(ChronicleAnimations.springBouncy, value: isChecked)
    }
}

// MARK: - Habit Detail View
struct HabitDetailView: View {
    let habit: Habit
    @Bindable var vm: HabitsViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    private var color: Color { Color(hex: habit.colorHex) }

    var body: some View {
        ScrollView {
            VStack(spacing: ChronicleSpacing.xl2) {

                // Header
                VStack(spacing: ChronicleSpacing.m) {
                    ZStack {
                        Circle()
                            .fill(color.opacity(0.1))
                            .frame(width: 80, height: 80)
                        Image(systemName: habit.icon)
                            .font(.system(size: 34, weight: .medium))
                            .foregroundStyle(color)
                    }

                    Text(habit.name)
                        .font(.system(size: 24, weight: .bold, design: .rounded))

                    HStack(spacing: ChronicleSpacing.xl) {
                        statPill(icon: "flame.fill",       value: "\(habit.streak)",           label: "streak", color: .orange)
                        statPill(icon: "star.fill",        value: "\(habit.longestStreak)",     label: "best",   color: .yellow)
                        statPill(icon: "checkmark.circle", value: "\(habit.totalCompletions)",  label: "total",  color: color)
                    }
                }
                .padding(.top, ChronicleSpacing.xl)

                // Heatmap
                VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                    Text("Activity").sectionHeader()

                    HeatmapView(
                        data: vm.heatmapData(for: habit),
                        color: color,
                        weeks: 18
                    )
                    .frame(height: 12 * 7 + 3 * 6)
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                // Recent completions
                VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                    Text("Recent").sectionHeader()
                        .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                    ForEach(habit.completions.sorted { $0.completedAt > $1.completedAt }.prefix(7)) { c in
                        HStack {
                            Text(c.completedAt.relativeLabel)
                                .font(.system(size: 14))
                            Spacer()
                            Text(c.completedAt.timeLabel)
                                .font(.system(size: 13).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                        .padding(.vertical, ChronicleSpacing.xs)
                    }
                }

                Spacer(minLength: 90)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(habit.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu {
                HabitActions(habit: habit, vm: vm) { confirmDelete = true }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
        .confirmationDialog("Delete this habit?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                dismiss()
                try? vm.delete(habit, context: context)
            }
        } message: {
            Text("Its history will be deleted too. Archive it instead to keep the history.")
        }
    }

    private func statPill(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Add Habit Sheet
struct AddHabitSheet: View {
    @Bindable var vm: HabitsViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Name & Icon") {
                    HStack {
                        // Preview of the icon and color picked below
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color(hex: vm.newColorHex).opacity(0.15))
                                .frame(width: 44, height: 44)
                            Image(systemName: vm.newIcon)
                                .font(.system(size: 20))
                                .foregroundStyle(Color(hex: vm.newColorHex))
                        }

                        TextField("Habit name", text: $vm.newName)
                            .font(.system(size: 16))
                    }
                }

                Section("Color") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: ChronicleSpacing.m) {
                            ForEach(HabitsViewModel.habitColors, id: \.self) { hex in
                                Button {
                                    ChronicleAnimations.selection()
                                    vm.newColorHex = hex
                                } label: {
                                    Circle()
                                        .fill(Color(hex: hex))
                                        .frame(width: 32, height: 32)
                                        .overlay {
                                            if vm.newColorHex == hex {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 12, weight: .bold))
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                        .scaleEffect(vm.newColorHex == hex ? 1.15 : 1)
                                        .animation(ChronicleAnimations.springBouncy, value: vm.newColorHex)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, ChronicleSpacing.xs)
                    }
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: ChronicleSpacing.m) {
                        ForEach(HabitsViewModel.habitIcons, id: \.self) { icon in
                            Button {
                                ChronicleAnimations.selection()
                                vm.newIcon = icon
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(vm.newIcon == icon ? Color(hex: vm.newColorHex).opacity(0.15) : Color(uiColor: .systemGray5))
                                        .frame(width: 40, height: 40)
                                    Image(systemName: icon)
                                        .font(.system(size: 18))
                                        .foregroundStyle(vm.newIcon == icon ? Color(hex: vm.newColorHex) : Color(uiColor: .systemGray2))
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, ChronicleSpacing.xs)
                }

                Section("Frequency") {
                    Picker("Frequency", selection: $vm.newFrequency) {
                        ForEach(HabitFrequency.allCases) { f in
                            Text(f.label).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)

                    if vm.newFrequency == .custom { dayPicker }
                }

                Section("Category (optional)") {
                    TextField("e.g. Health, Learning, Fitness", text: $vm.newCategory)
                }

                Section("Reminder") {
                    Toggle("Reminder", isOn: Binding(
                        get: { vm.newReminder != nil },
                        set: { vm.newReminder = $0 ? Date() : nil }
                    ))

                    if vm.newReminder != nil {
                        DatePicker("Time", selection: Binding(
                            get: { vm.newReminder ?? .now },
                            set: { vm.newReminder = $0 }
                        ), displayedComponents: .hourAndMinute)
                    }
                }
            }
            .navigationTitle(vm.editingHabit == nil ? "New Habit" : "Edit Habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        try? vm.saveHabit(context: context)
                        dismiss()
                    }
                    .disabled(!vm.isFormValid)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Days for custom habits
    private var dayPicker: some View {
        let cal = Calendar.current
        let order = (0..<7).map { (cal.firstWeekday - 1 + $0) % 7 }
        return HStack {
            ForEach(order, id: \.self) { day in
                let isOn = vm.newCustomDays.contains(day)
                Button {
                    ChronicleAnimations.selection()
                    if isOn { vm.newCustomDays.remove(day) } else { vm.newCustomDays.insert(day) }
                } label: {
                    Text(cal.veryShortWeekdaySymbols[day])
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isOn ? .white : .secondary)
                        .frame(width: 36, height: 36)
                        .background(isOn ? Color(hex: vm.newColorHex) : Color(uiColor: .systemGray5), in: Circle())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(cal.weekdaySymbols[day])
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
}
