import SwiftUI
import SwiftData

struct FocusHomeView: View {
    @State private var vm = FocusViewModel()
    @Environment(\.modelContext) private var context
    @State private var showSession = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {
                    statsRow
                    modeSelector
                    if vm.focusType == .custom { customDurationPicker }
                    titleField
                    startButton
                    if !vm.sessions.isEmpty { historySection }
                    Spacer(minLength: 90)
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.top, ChronicleSpacing.m)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Focus")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                vm.loadHistory(context: context)
                applyPendingFocusIntent()
            }
            .fullScreenCover(isPresented: $showSession, onDismiss: { vm.loadHistory(context: context) }) {
                FocusSessionView(vm: vm)
            }
        }
    }

    // MARK: - Stats
    private var statsRow: some View {
        HStack(spacing: ChronicleSpacing.m) {
            focusStat(icon: "timer",       label: "Today",    value: "\(vm.todayFocusMinutes)m")
            focusStat(icon: "flame.fill",  label: "This Week", value: String(format: "%.1fh", vm.weekFocusHours))
            focusStat(icon: "checkmark.circle.fill", label: "Total Sessions", value: "\(vm.totalSessions)")
        }
    }

    private func focusStat(icon: String, label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(ChronicleColors.focus)
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit())
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }

    // MARK: - Mode selector
    private var modeSelector: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Mode").sectionHeader()

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: ChronicleSpacing.m) {
                ForEach(FocusType.allCases) { type in
                    FocusModeCard(
                        type: type,
                        isSelected: vm.focusType == type
                    ) {
                        ChronicleAnimations.selection()
                        withAnimation(ChronicleAnimations.spring) { vm.focusType = type }
                    }
                }
            }
        }
    }

    // MARK: - Custom duration
    @ViewBuilder
    private var customDurationPicker: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            HStack {
                Text("Duration").sectionHeader()
                Spacer()
                Text("\(vm.customDuration) min")
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundStyle(ChronicleColors.focus)
            }

            Slider(value: Binding(
                get: { Double(vm.customDuration) },
                set: { vm.customDuration = Int($0) }
            ), in: 5...120, step: 5)
            .tint(ChronicleColors.focus)
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }

    // MARK: - Title field
    private var titleField: some View {
        HStack {
            Image(systemName: "tag")
                .foregroundStyle(.secondary)
            TextField("What are you working on? (optional)", text: $vm.sessionTitle)
                .font(.system(size: 15))
        }
        .padding(ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }

    // MARK: - Start button
    private var startButton: some View {
        Button {
            ChronicleAnimations.impact(.medium)
            vm.start(context: context)
            showSession = true
        } label: {
            HStack(spacing: ChronicleSpacing.s) {
                Image(systemName: "play.fill")
                    .font(.system(size: 14))
                Text("Start \(vm.focusType.label)")
                    .font(.system(size: 17, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                LinearGradient(
                    colors: [ChronicleColors.focus, ChronicleColors.focus.opacity(0.7)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .shadow(color: ChronicleColors.focus.opacity(0.35), radius: 12, y: 6)
        }
        .buttonStyle(ScaleButtonStyle())
    }

    // MARK: - History
    private var historySection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Recent Sessions").sectionHeader()

            ForEach(vm.sessions.prefix(5)) { session in
                FocusHistoryRow(session: session)
            }
        }
    }

    // MARK: - Pending intent from Capture sheet
    private func applyPendingFocusIntent() {
        let key  = "chronicle.pendingFocusDuration"
        let tKey = "chronicle.pendingFocusType"
        guard let seconds = UserDefaults.standard.value(forKey: key) as? Int, seconds > 0 else { return }

        let typeRaw = UserDefaults.standard.string(forKey: tKey) ?? FocusType.pomodoro.rawValue
        if let ft = FocusType(rawValue: typeRaw) {
            vm.focusType = ft
        }
        // If duration doesn't match a preset, use custom
        let minutes = seconds / 60
        let preset = FocusType.allCases.first(where: { $0.defaultDuration == seconds && $0 != .custom })
        if preset == nil {
            vm.focusType     = .custom
            vm.customDuration = minutes
        }

        // Clear the intent
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: tKey)

        // Auto-open session screen
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            showSession = true
        }
    }
}

// MARK: - Focus Mode Card
private struct FocusModeCard: View {
    let type: FocusType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: ChronicleSpacing.s) {
                Image(systemName: type.icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(isSelected ? .white : ChronicleColors.focus)

                Text(type.label)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isSelected ? Color.white : Color.primary)

                Text("\(type.defaultDuration / 60) min")
                    .font(.system(size: 12, weight: .regular).monospacedDigit())
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, ChronicleSpacing.l)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(LinearGradient(
                            colors: [ChronicleColors.focus, ChronicleColors.focus.opacity(0.7)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ))
                } else {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemGroupedBackground))
                }
            }
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - History Row
struct FocusHistoryRow: View {
    let session: FocusSession

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.sessionTitle ?? session.focusType.label)
                    .font(.system(size: 14, weight: .semibold))
                Text(session.startedAt.relativeLabel)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(session.durationFormatted)
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundStyle(ChronicleColors.focus)

                Image(systemName: session.wasCompleted ? "checkmark.circle.fill" : "xmark.circle")
                    .font(.system(size: 12))
                    .foregroundStyle(session.wasCompleted ? Color.green : Color.secondary)
            }
        }
        .padding(ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Live Focus Session View
struct FocusSessionView: View {
    @Bindable var vm: FocusViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var pulseScale = 1.0

    var body: some View {
        ZStack {
            // Dark background
            Color(hex: "080812").ignoresSafeArea()

            // Ambient glow
            Circle()
                .fill(ChronicleColors.focus.opacity(vm.phase == .focusing ? 0.15 : 0.05))
                .frame(width: 400)
                .blur(radius: 80)
                .scaleEffect(pulseScale)
                .animation(
                    vm.phase == .focusing
                    ? .easeInOut(duration: 2).repeatForever(autoreverses: true)
                    : .default,
                    value: pulseScale
                )

            VStack(spacing: 0) {
                // Dismiss / Stop
                HStack {
                    Button {
                        vm.stop(context: context)
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.5))
                            .padding(ChronicleSpacing.m)
                            .background(Circle().fill(.white.opacity(0.08)))
                    }
                    Spacer()

                    if let title = vm.sessionTitle.isBlank ? nil : vm.sessionTitle {
                        Text(title)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()

                    // Invisible balance
                    Color.clear.frame(width: 44, height: 44)
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.top, ChronicleSpacing.xl2)

                Spacer()

                // Timer ring
                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.05), lineWidth: 12)

                    Circle()
                        .trim(from: 0, to: vm.progressFraction)
                        .stroke(
                            AngularGradient(
                                colors: [ChronicleColors.focus, ChronicleColors.focus.opacity(0.3), ChronicleColors.focus],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(ChronicleAnimations.easeQuick, value: vm.progressFraction)

                    VStack(spacing: ChronicleSpacing.s) {
                        Text(vm.remainingFormatted)
                            .font(.system(size: 64, weight: .thin, design: .monospaced))
                            .foregroundStyle(.white)
                            .monospacedDigit()

                        Text(vm.phase == .paused ? "Paused" : vm.focusType.label)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .frame(width: 280, height: 280)

                Spacer()

                // Controls
                if vm.phase == .completed {
                    completedView
                } else {
                    controls
                }

                Spacer(minLength: ChronicleSpacing.xl4)
            }
        }
        .onAppear {
            pulseScale = 1.08
        }
        .onChange(of: vm.phase) { _, phase in
            if phase == .completed {
                dismiss()
            }
        }
    }

    private var controls: some View {
        HStack(spacing: ChronicleSpacing.xl3) {
            // Stop
            Button {
                vm.stop(context: context)
                dismiss()
            } label: {
                ZStack {
                    Circle()
                        .fill(.white.opacity(0.08))
                        .frame(width: 64, height: 64)
                    Image(systemName: "stop.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .buttonStyle(ScaleButtonStyle())

            // Pause / Resume
            Button {
                vm.togglePause()
            } label: {
                ZStack {
                    Circle()
                        .fill(ChronicleColors.focus)
                        .frame(width: 80, height: 80)
                        .shadow(color: ChronicleColors.focus.opacity(0.5), radius: 16, y: 6)
                    Image(systemName: vm.phase == .paused ? "play.fill" : "pause.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(ScaleButtonStyle())

            // Placeholder for symmetry
            Color.clear.frame(width: 64, height: 64)
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    private var completedView: some View {
        VStack(spacing: ChronicleSpacing.xl) {
            VStack(spacing: ChronicleSpacing.s) {
                Text("🎉")
                    .font(.system(size: 48))
                Text("Session Complete!")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(vm.plannedDuration / 60) minutes of focused work.")
                    .foregroundStyle(.white.opacity(0.6))
            }

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 160, height: 52)
                    .background(ChronicleColors.focus, in: Capsule())
            }
            .buttonStyle(ScaleButtonStyle())
        }
    }
}
