import SwiftUI
import SwiftData

struct OnboardingView: View {
    @State private var step: Int = 0
    @State private var displayName: String = ""
    @State private var username: String = ""
    @State private var selectedAccent: ChronicleColors.Accent = .chronicle
    @State private var isCreating = false

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var context

    @State private var showImporter = false

    private let steps = 2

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
                    themeStep.tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(ChronicleAnimations.springLarge, value: step)

                if step == 0 {
                    Button("Restore a backup") { showImporter = true }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.bottom, ChronicleSpacing.l)
                }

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
                    .disabled(!isNameValid)
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.bottom, ChronicleSpacing.xl4)
            }
        }
        .preferredColorScheme(.dark)
        .restoresBackup(isPresented: $showImporter) {
            withAnimation(ChronicleAnimations.springLarge) { appState.completeOnboarding() }
        }
    }

    /// Usernames only matter once there are accounts.
    private var isNameValid: Bool {
        !displayName.isBlank && (!Features.accounts || username.isValidUsername)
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

            Text("No account needed. Everything you write stays on this iPhone.")
                .font(ChronicleTypography.subheadline)
                .foregroundStyle(.white.opacity(0.5))

            VStack(spacing: ChronicleSpacing.m) {
                ChronicleTextField(
                    placeholder: "Your name",
                    text: $displayName,
                    icon: "person",
                    textContentType: .name
                )

                if Features.accounts {
                    ChronicleTextField(
                        placeholder: "Nickname (e.g. alexchen)",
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
            }
            .animation(ChronicleAnimations.easeStandard, value: username)

            Spacer()
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    // MARK: - Step 2: Theme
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
        guard isNameValid else { return }
        isCreating = true

        let profile = UserProfile(
            username: Features.accounts ? username.lowercased() : "me",
            displayName: displayName.trimmingCharacters(in: .whitespaces),
            accentColorID: selectedAccent.rawValue
        )
        context.insert(profile)
        try? context.save()
        Persistence.refresh(context: context)

        appState.accentColorID = selectedAccent.rawValue
        appState.savePreferences()

        withAnimation(ChronicleAnimations.springLarge) {
            appState.completeOnboarding()
        }
    }
}
