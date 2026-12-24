import SwiftUI
import SwiftData

struct GoalsHomeView: View {
    @State private var vm = GoalsViewModel()
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {
                    if !vm.activeGoals.isEmpty { overviewCard }
                    goalsList
                    Spacer(minLength: 90)
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.top, ChronicleSpacing.m)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Goals")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        vm.showAddGoal = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(ChronicleColors.goals)
                    }
                }
            }
            .sheet(isPresented: $vm.showAddGoal, onDismiss: { vm.load(context: context) }) {
                AddGoalSheet(vm: vm)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(ChronicleSpacing.largeRadius)
            }
            .onAppear { vm.load(context: context) }
        }
    }

    // MARK: - Overview card
    private var overviewCard: some View {
        ChronicleCard(moduleColor: ChronicleColors.goals) {
            HStack(spacing: ChronicleSpacing.xl) {
                VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                    Text("Active Goals")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)

                    Text("\(vm.activeGoals.count)")
                        .font(.system(size: 36, weight: .bold, design: .rounded).monospacedDigit())

                    HStack(spacing: ChronicleSpacing.s) {
                        if !vm.overdueGoals.isEmpty {
                            Label("\(vm.overdueGoals.count) overdue", systemImage: "exclamationmark.circle.fill")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.red)
                        }
                        Label("\(vm.completedGoals.count) done", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.green)
                    }
                }

                Spacer()

                StatRing(progress: vm.overallProgress, lineWidth: 7, color: ChronicleColors.goals) {
                    VStack(spacing: 1) {
                        Text("\(Int(vm.overallProgress * 100))%")
                            .font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(ChronicleColors.goals)
                        Text("avg")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(width: 70, height: 70)
            }
        }
    }

    // MARK: - Goals list
    @ViewBuilder
    private var goalsList: some View {
        if vm.goals.isEmpty {
            EmptyStateView(
                icon: "target",
                title: "Set your first goal",
                message: "Break big dreams into milestones. Chronicle tracks every step.",
                accentColor: ChronicleColors.goals,
                actionLabel: "Create a Goal",
                action: { vm.showAddGoal = true }
            )
        } else {
            VStack(spacing: ChronicleSpacing.s) {
                goalLinks(vm.activeGoals)

                if !vm.completedGoals.isEmpty {
                    Text("Completed").sectionHeader()
                        .padding(.top, ChronicleSpacing.m)

                    goalLinks(vm.completedGoals)
                }
                let parked = vm.goals.filter { $0.goalStatus == .paused || $0.goalStatus == .failed }
                if !parked.isEmpty {
                    Text("Paused").sectionHeader()
                        .padding(.top, ChronicleSpacing.m)
                    goalLinks(parked)
                }
            }
        }
    }

    private func goalLinks(_ goals: [Goal]) -> some View {
        ForEach(goals.prefix(50)) { goal in
            NavigationLink { GoalDetailView(goal: goal, vm: vm) } label: {
                GoalCard(goal: goal)
            }
            .buttonStyle(.plain)
            .slideIn()
        }
    }
}

// MARK: - Goal Card
private struct GoalCard: View {
    let goal: Goal
    private var color: Color { Color(hex: goal.colorHex) }

    var body: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            HStack(spacing: ChronicleSpacing.m) {
                // Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(color.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: goal.icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(color)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.title)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)

                    HStack(spacing: ChronicleSpacing.xs) {
                        Text(goal.category)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)

                        if let days = goal.daysRemaining {
                            Text("·")
                                .foregroundStyle(.quaternary)
                            Text(days >= 0 ? "\(days)d left" : "\(-days)d overdue")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(days >= 0 ? Color.secondary : Color.red)
                        }
                    }
                }

                Spacer()

                // Progress ring
                ProgressRing(
                    progress: goal.displayProgress,
                    lineWidth: 4,
                    color: color,
                    showPercentage: true,
                    size: 42
                )
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(color.opacity(0.08))
                    Capsule()
                        .fill(LinearGradient(
                            colors: [color, color.opacity(0.6)],
                            startPoint: .leading, endPoint: .trailing
                        ))
                        .frame(width: geo.size.width * goal.displayProgress)
                        .animation(ChronicleAnimations.springLarge, value: goal.displayProgress)
                }
            }
            .frame(height: 5)

            // Milestone preview
            if !goal.milestones.isEmpty {
                Text("\(goal.completedMilestones) of \(goal.milestones.count) milestones")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .overlay(
                    goal.goalStatus == .completed
                    ? RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous)
                        .stroke(Color.green.opacity(0.3), lineWidth: 1)
                    : nil
                )
        )
    }
}

// MARK: - Goal Detail View
struct GoalDetailView: View {
    let goal: Goal
    let vm: GoalsViewModel
    @Environment(\.modelContext) private var context
    @State private var newMilestone = ""
    @State private var showAddMilestone = false
    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss
    private var color: Color { Color(hex: goal.colorHex) }

    var body: some View {
        ScrollView {
            VStack(spacing: ChronicleSpacing.xl2) {
                // Hero
                VStack(spacing: ChronicleSpacing.l) {
                    ZStack {
                        Circle().fill(color.opacity(0.1)).frame(width: 80, height: 80)
                        Image(systemName: goal.icon)
                            .font(.system(size: 34, weight: .medium))
                            .foregroundStyle(color)
                    }

                    VStack(spacing: ChronicleSpacing.xs) {
                        Text(goal.title)
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .multilineTextAlignment(.center)

                        Text(goal.category)
                            .font(ChronicleTypography.subheadline)
                            .foregroundStyle(.secondary)

                        if let desc = goal.desc {
                            Text(desc)
                                .font(ChronicleTypography.footnote)
                                .foregroundStyle(.tertiary)
                                .multilineTextAlignment(.center)
                        }
                    }

                    // Big progress ring
                    StatRing(progress: goal.displayProgress, lineWidth: 10, color: color) {
                        VStack(spacing: 2) {
                            Text("\(Int(goal.displayProgress * 100))%")
                                .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(color)
                            Text("complete")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 110, height: 110)
                }
                .padding(.top, ChronicleSpacing.xl)

                // Milestones
                VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                    HStack {
                        Text("Milestones").sectionHeader()
                        Spacer()
                        Button {
                            showAddMilestone = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(color)
                        }
                    }

                    if goal.milestones.isEmpty {
                        Text("Add milestones to track your progress step by step.")
                            .font(ChronicleTypography.footnote)
                            .foregroundStyle(.tertiary)
                            .padding(.vertical, ChronicleSpacing.m)
                    } else {
                        ForEach(goal.milestones.sorted { $0.order < $1.order }) { m in
                            MilestoneRow(milestone: m) {
                                try? vm.toggleMilestone(m, goal: goal, context: context)
                            }
                        }
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                progressControls
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                Spacer(minLength: 90)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu {
                if goal.goalStatus == .active {
                    Button("Pause", systemImage: "pause.circle") { try? vm.setStatus(.paused, for: goal, context: context) }
                } else {
                    Button("Make active", systemImage: "arrow.uturn.backward") { try? vm.setStatus(.active, for: goal, context: context) }
                }
                Button("Delete", systemImage: "trash", role: .destructive) { confirmDelete = true }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
        .confirmationDialog("Delete this goal?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                dismiss()
                try? vm.delete(goal, context: context)
            }
        } message: {
            Text("Its milestones will be deleted too.")
        }
        .alert("New Milestone", isPresented: $showAddMilestone) {
            TextField("Milestone title", text: $newMilestone)
            Button("Add") {
                try? vm.addMilestone(title: newMilestone, to: goal, context: context)
                newMilestone = ""
            }
            Button("Cancel", role: .cancel) { newMilestone = "" }
        }
    }

    // MARK: - Progress and completion
    @ViewBuilder
    private var progressControls: some View {
        if goal.goalStatus == .completed {
            Label("Completed \(goal.completedAt?.relativeLabel ?? "")", systemImage: "checkmark.seal.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.green)
        } else {
            VStack(spacing: ChronicleSpacing.l) {
                if goal.milestones.isEmpty {
                    VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                        Text("Progress").sectionHeader()
                        Slider(value: Binding(
                            get: { goal.progressValue },
                            set: { goal.progressValue = $0 }
                        ), in: 0...1, step: 0.05) { editing in
                            if !editing { try? vm.setProgress(goal.progressValue, for: goal, context: context) }
                        }
                        .tint(color)
                        .accessibilityLabel("Progress")
                    }
                }
                PrimaryButton("Mark as Completed") {
                    withAnimation(ChronicleAnimations.spring) { try? vm.complete(goal, context: context) }
                }
            }
        }
    }
}

// MARK: - Milestone Row
private struct MilestoneRow: View {
    let milestone: Milestone
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            Button(action: {
                ChronicleAnimations.impact(.light)
                onToggle()
            }) {
                Image(systemName: milestone.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(milestone.isCompleted ? ChronicleColors.goals : Color.secondary)
                    .animation(ChronicleAnimations.springBouncy, value: milestone.isCompleted)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 1) {
                Text(milestone.title)
                    .font(.system(size: 14, weight: milestone.isCompleted ? .regular : .medium))
                    .strikethrough(milestone.isCompleted)
                    .foregroundStyle(milestone.isCompleted ? .tertiary : .primary)

                if let completed = milestone.completedAt {
                    Text(completed.relativeLabel)
                        .font(.system(size: 11))
                        .foregroundStyle(.quaternary)
                }
            }

            Spacer()
        }
        .padding(ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Add Goal Sheet
struct AddGoalSheet: View {
    @Bindable var vm: GoalsViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Goal") {
                    TextField("What do you want to achieve?", text: $vm.formTitle)
                        .font(.system(size: 16))
                    TextField("Description (optional)", text: $vm.formDesc, axis: .vertical)
                        .lineLimit(3...)
                }

                Section("Category") {
                    Picker("Category", selection: $vm.formCategory) {
                        ForEach(GoalsViewModel.categories, id: \.self) { Text($0).tag($0) }
                    }
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: ChronicleSpacing.m) {
                        ForEach(GoalsViewModel.icons, id: \.self) { icon in
                            Button {
                                ChronicleAnimations.selection()
                                vm.formIcon = icon
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(vm.formIcon == icon
                                              ? Color(hex: vm.formColorHex).opacity(0.15)
                                              : Color(uiColor: .systemGray5))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: icon)
                                        .font(.system(size: 20))
                                        .foregroundStyle(vm.formIcon == icon
                                                         ? Color(hex: vm.formColorHex)
                                                         : Color(uiColor: .systemGray2))
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Deadline") {
                    Toggle("Set a deadline", isOn: Binding(
                        get: { vm.formDeadline != nil },
                        set: { vm.formDeadline = $0 ? Calendar.current.date(byAdding: .month, value: 1, to: .now)! : nil }
                    ))
                    if vm.formDeadline != nil {
                        DatePicker("Due date", selection: Binding($vm.formDeadline)!, displayedComponents: .date)
                    }
                }

                Section("Privacy") {
                    Toggle("Private goal", isOn: $vm.formIsPrivate)
                }
            }
            .navigationTitle("New Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { vm.clearForm(); dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        try? vm.createGoal(context: context)
                        dismiss()
                    }
                    .disabled(vm.formTitle.isBlank)
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
