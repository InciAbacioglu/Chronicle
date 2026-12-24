import SwiftUI
import SwiftData

struct OnboardingView: View {
    @State private var step: Int = 0
    @State private var displayName: String = ""
    @State private var username: String = ""
    @State private var selectedInterests: Set<String> = []
    @State private var selectedAccent: ChronicleColors.Accent = .chronicle
    @State private var isCreating = false

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var context

    private let steps = 3

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0A0A0F"), Color(hex: "111128")],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Progress indicator
                HStack(spacing: ChronicleSpacing.s) {
                    ForEach(0..<steps, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(i <= step ? selectedAccent.color : .white.opacity(0.15))
                            .frame(height: 3)
                            .animation(ChronicleAnimations.spring, value: step)
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.top, ChronicleSpacing.xl2)

                // Step content
                TabView(selection: $step) {
                    nameStep.tag(0)
                    interestStep.tag(1)
                    themeStep.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(ChronicleAnimations.springLarge, value: step)

                // Navigation
                HStack(spacing: ChronicleSpacing.m) {
                    if step > 0 {
                        Button {
                            ChronicleAnimations.impact(.light)
                            withAnimation { step -= 1 }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.6))
                                .frame(width: 52, height: 52)
                                .background(.white.opacity(0.06), in: Circle())
                        }
                    }

                    PrimaryButton(
                        step < steps - 1 ? "Continue" : "Start my journey",
                        isLoading: isCreating
                    ) {
                        if step < steps - 1 {
                            withAnimation { step += 1 }
                        } else {
                            createProfile()
                        }
                    }
                    .disabled(step == 0 && (displayName.isBlank || username.isBlank))
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.bottom, ChronicleSpacing.xl4)
            }
        }
    }

    // MARK: - Step 1: Name
    private var nameStep: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.xl2) {
            Spacer()

            VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                Text("👋 Welcome to")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))

                Text("Chronicle")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            Text("Let's set up your profile.")
                .font(ChronicleTypography.subheadline)
                .foregroundStyle(.white.opacity(0.5))

            VStack(spacing: ChronicleSpacing.m) {
                ChronicleTextField(
                    placeholder: "Your name",
                    text: $displayName,
                    icon: "person",
                    textContentType: .name
                )

                ChronicleTextField(
                    placeholder: "Username (e.g. alexchen)",
                    text: $username,
                    icon: "at"
                )

                if !username.isBlank && !username.isValidUsername {
                    HStack(spacing: ChronicleSpacing.xs) {
                        Image(systemName: "exclamationmark.circle")
                        Text("3–20 characters, letters, numbers, _ and . only")
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(.orange)
                    .transition(.opacity)
                }
            }
            .animation(ChronicleAnimations.easeStandard, value: username)

            Spacer()
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    // MARK: - Step 2: Interests
    private var interestStep: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.xl2) {
            Spacer()

            VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                Text("What do you love?")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Select everything that fits. This personalizes your experience.")
                    .font(ChronicleTypography.subheadline)
                    .foregroundStyle(.white.opacity(0.5))
            }

            FlowLayout(spacing: ChronicleSpacing.s) {
                ForEach(interests, id: \.self) { interest in
                    interestChip(interest)
                }
            }

            Spacer()
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    @ViewBuilder
    private func interestChip(_ label: String) -> some View {
        let isSelected = selectedInterests.contains(label)
        Button {
            ChronicleAnimations.selection()
            withAnimation(ChronicleAnimations.spring) {
                if isSelected { selectedInterests.remove(label) }
                else          { selectedInterests.insert(label) }
            }
        } label: {
            Text(label)
                .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? selectedAccent.color : .white.opacity(0.6))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background {
                    Capsule()
                        .fill(isSelected ? selectedAccent.color.opacity(0.15) : .white.opacity(0.07))
                        .overlay(Capsule().stroke(
                            isSelected ? selectedAccent.color.opacity(0.5) : .white.opacity(0.12),
                            lineWidth: 1
                        ))
                }
        }
        .buttonStyle(.plain)
        .scaleEffect(isSelected ? 1.05 : 1)
        .animation(ChronicleAnimations.springBouncy, value: isSelected)
    }

    private let interests = [
        "📚 Books", "🎬 Movies", "📺 TV Shows", "🎌 Anime", "🎮 Games",
        "🎵 Music", "✍️ Writing", "🧘 Wellness", "💪 Fitness", "🍳 Cooking",
        "✈️ Travel", "📸 Photography", "🎨 Art", "💻 Technology", "🔬 Science",
        "🌿 Nature", "💰 Finance", "🧠 Learning", "🏃 Running", "🎯 Productivity",
    ]

    // MARK: - Step 3: Theme
    private var themeStep: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.xl2) {
            Spacer()

            VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                Text("Choose your color")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("You can always change this later in settings.")
                    .font(ChronicleTypography.subheadline)
                    .foregroundStyle(.white.opacity(0.5))
            }

            VStack(spacing: ChronicleSpacing.m) {
                ForEach(ChronicleColors.Accent.allCases) { accent in
                    Button {
                        ChronicleAnimations.selection()
                        withAnimation(ChronicleAnimations.spring) { selectedAccent = accent }
                    } label: {
                        HStack(spacing: ChronicleSpacing.m) {
                            Circle()
                                .fill(accent.color)
                                .frame(width: 36, height: 36)
                                .overlay {
                                    if selectedAccent == accent {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .scaleEffect(selectedAccent == accent ? 1.1 : 1)

                            Text(accent.displayName)
                                .font(.system(size: 16, weight: selectedAccent == accent ? .semibold : .regular))
                                .foregroundStyle(.white)

                            Spacer()
                        }
                        .padding(ChronicleSpacing.m)
                        .background {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(selectedAccent == accent ? accent.color.opacity(0.12) : .white.opacity(0.05))
                                .overlay {
                                    if selectedAccent == accent {
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(accent.color.opacity(0.4), lineWidth: 1)
                                    }
                                }
                        }
                    }
                    .buttonStyle(.plain)
                    .animation(ChronicleAnimations.springBouncy, value: selectedAccent)
                }
            }

            Spacer()
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    // MARK: - Create profile
    private func createProfile() {
        guard !displayName.isBlank, username.isValidUsername else { return }
        isCreating = true

        let profile = UserProfile(
            username: username.lowercased(),
            displayName: displayName,
            interests: Array(selectedInterests),
            accentColorID: selectedAccent.rawValue
        )
        context.insert(profile)
        try? context.save()

        appState.accentColorID = selectedAccent.rawValue
        appState.savePreferences()

        withAnimation(ChronicleAnimations.springLarge) {
            appState.completeOnboarding()
        }
    }
}

// MARK: - Flow layout for interest chips
struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(width: proposal.width ?? 0, subviews: subviews)
        let height = rows.map(\.height).reduce(0, +) + CGFloat(max(rows.count - 1, 0)) * spacing
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(width: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for (subview, size) in zip(row.views, row.sizes) {
                subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var views: [LayoutSubview] = []
        var sizes: [CGSize] = []
        var height: CGFloat = 0
    }

    private func computeRows(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        var x: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width && !rows.last!.views.isEmpty {
                rows.append(Row())
                x = 0
            }
            rows[rows.count - 1].views.append(subview)
            rows[rows.count - 1].sizes.append(size)
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
            x += size.width + spacing
        }
        return rows
    }
}
