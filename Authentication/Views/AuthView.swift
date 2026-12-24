import SwiftUI

/// Root authentication container. Switches between Landing, Sign In, Sign Up, Forgot Password.
struct AuthView: View {

    @State private var viewModel = AuthViewModel()
    @Environment(AppState.self) private var appState

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    Color(hex: "0A0A0F"),
                    Color(hex: "0F0F1A"),
                    Color(hex: "141428")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Ambient glow
            Circle()
                .fill(appState.accentColor.opacity(0.12))
                .frame(width: 400)
                .blur(radius: 80)
                .offset(x: -60, y: -120)
                .allowsHitTesting(false)

            Circle()
                .fill(ChronicleColors.social.opacity(0.08))
                .frame(width: 300)
                .blur(radius: 60)
                .offset(x: 100, y: 200)
                .allowsHitTesting(false)

            // Content
            Group {
                switch viewModel.screen {
                case .landing:       LandingView(viewModel: viewModel)
                case .signIn:        SignInView(viewModel: viewModel)
                case .signUp:        SignUpView(viewModel: viewModel)
                case .forgotPassword: ForgotPasswordView(viewModel: viewModel)
                }
            }
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
        }
        .animation(ChronicleAnimations.springLarge, value: viewModel.screen)
        .onAppear {
            viewModel.onAuthenticated = { user in
                withAnimation(ChronicleAnimations.springLarge) {
                    appState.currentUserID    = user.uid
                    appState.isAuthenticated  = true
                }
            }
        }
        .alert("Something went wrong", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}

// MARK: - Landing
private struct LandingView: View {
    @Bindable var viewModel: AuthViewModel

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Logo + wordmark
            VStack(spacing: ChronicleSpacing.l) {
                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(LinearGradient(
                            colors: [Color(hex: "6366F1"), Color(hex: "8B5CF6")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 80, height: 80)
                        .shadow(color: Color(hex: "6366F1").opacity(0.5), radius: 20, y: 8)

                    Image(systemName: "sparkles.rectangle.stack.fill")
                        .font(.system(size: 36, weight: .medium))
                        .foregroundStyle(.white)
                }
                .slideIn()

                VStack(spacing: ChronicleSpacing.xs) {
                    Text("Chronicle")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .slideIn(delay: 0.05)

                    Text("Your life, remembered.")
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.white.opacity(0.55))
                        .slideIn(delay: 0.1)
                }
            }

            Spacer()

            // Feature pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ChronicleSpacing.s) {
                    ForEach(features, id: \.0) { feature in
                        FeaturePill(icon: feature.1, label: feature.0)
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
            .slideIn(delay: 0.15)

            Spacer().frame(height: ChronicleSpacing.xl3)

            // CTA buttons
            VStack(spacing: ChronicleSpacing.m) {
                PrimaryButton("Get Started") {
                    viewModel.screen = .signUp
                }
                .slideIn(delay: 0.2)

                Button("I already have an account") {
                    viewModel.screen = .signIn
                }
                .font(ChronicleTypography.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.6))
                .slideIn(delay: 0.25)
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            .padding(.bottom, ChronicleSpacing.xl6)
        }
    }

    private let features: [(String, String)] = [
        ("Books", "book.fill"),
        ("Movies", "film.fill"),
        ("Journal", "pencil.and.outline"),
        ("Habits", "flame.fill"),
        ("Goals", "target"),
        ("Focus", "timer"),
        ("Social", "person.2.fill"),
        ("AI Insights", "sparkles"),
    ]
}

private struct FeaturePill: View {
    let icon: String
    let label: String

    var body: some View {
        HStack(spacing: ChronicleSpacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
            Text(label)
                .font(.system(size: 13, weight: .medium))
        }
        .foregroundStyle(.white.opacity(0.8))
        .padding(.horizontal, ChronicleSpacing.m)
        .padding(.vertical, ChronicleSpacing.s)
        .background(.white.opacity(0.08), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.12), lineWidth: 1))
    }
}
