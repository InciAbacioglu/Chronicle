import SwiftUI
import AuthenticationServices

struct SignUpView: View {
    @Bindable var viewModel: AuthViewModel
    @FocusState private var focus: Field?

    enum Field { case name, email, password, confirm }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                    Button {
                        viewModel.screen = .landing
                        viewModel.clearForm()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .padding(.bottom, ChronicleSpacing.xl)

                    Text("Create your account")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Start your life operating system today.")
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.white.opacity(0.55))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, ChronicleSpacing.xl4)
                .padding(.bottom, ChronicleSpacing.xl3)

                // Apple Sign-In (primary CTA)
                AppleSignInButton { result in
                    Task { await viewModel.handleAppleSignIn(result) }
                }
                .padding(.bottom, ChronicleSpacing.xl2)

                DividerWithLabel("or sign up with email")
                    .padding(.bottom, ChronicleSpacing.xl2)

                // Form
                VStack(spacing: ChronicleSpacing.m) {
                    ChronicleTextField(
                        placeholder: "Your name",
                        text: $viewModel.displayName,
                        icon: "person",
                        textContentType: .name
                    )
                    .focused($focus, equals: .name)
                    .submitLabel(.next)
                    .onSubmit { focus = .email }

                    ChronicleTextField(
                        placeholder: "Email address",
                        text: $viewModel.email,
                        icon: "envelope",
                        keyboardType: .emailAddress,
                        textContentType: .emailAddress
                    )
                    .focused($focus, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focus = .password }

                    VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
                        ChronicleTextField(
                            placeholder: "Password (min 8 chars)",
                            text: $viewModel.password,
                            icon: "lock",
                            isSecure: true,
                            textContentType: .newPassword
                        )
                        .focused($focus, equals: .password)
                        .submitLabel(.next)
                        .onSubmit { focus = .confirm }

                        // Password strength indicator
                        if !viewModel.password.isEmpty {
                            PasswordStrengthBar(strength: viewModel.passwordStrength)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .animation(ChronicleAnimations.easeStandard, value: viewModel.password.isEmpty)

                    ChronicleTextField(
                        placeholder: "Confirm password",
                        text: $viewModel.confirmPassword,
                        icon: "lock.fill",
                        isSecure: true,
                        textContentType: .newPassword
                    )
                    .focused($focus, equals: .confirm)
                    .submitLabel(.done)
                    .onSubmit { Task { await viewModel.signUp() } }

                    if !viewModel.confirmPassword.isEmpty &&
                       viewModel.password != viewModel.confirmPassword {
                        HStack(spacing: ChronicleSpacing.xs) {
                            Image(systemName: "xmark.circle.fill")
                            Text("Passwords don't match")
                        }
                        .font(.system(size: 13))
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(.opacity)
                    }
                }
                .animation(ChronicleAnimations.easeStandard, value: viewModel.confirmPassword)
                .padding(.bottom, ChronicleSpacing.xl2)

                PrimaryButton("Create Account", isLoading: viewModel.isLoading) {
                    Task { await viewModel.signUp() }
                }
                .disabled(!viewModel.isSignUpValid)
                .padding(.bottom, ChronicleSpacing.xl4)

                // Terms
                Text("By continuing, you agree to our [Terms of Service](https://chronicle.app/terms) and [Privacy Policy](https://chronicle.app/privacy).")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.4))
                    .multilineTextAlignment(.center)
                    .tint(Color(hex: "6366F1"))
                    .padding(.bottom, ChronicleSpacing.xl2)

                HStack(spacing: ChronicleSpacing.xs) {
                    Text("Already have an account?")
                        .foregroundStyle(.white.opacity(0.5))
                    Button("Sign in") {
                        viewModel.clearForm()
                        viewModel.screen = .signIn
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color(hex: "6366F1"))
                }
                .font(ChronicleTypography.subheadline)
                .padding(.bottom, ChronicleSpacing.xl6)
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

// MARK: - Password Strength Bar
private struct PasswordStrengthBar: View {
    let strength: PasswordStrength

    var body: some View {
        HStack(spacing: ChronicleSpacing.xs) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(.white.opacity(0.1))

                    RoundedRectangle(cornerRadius: 2)
                        .fill(strength.color)
                        .frame(width: geo.size.width * strength.fraction)
                        .animation(ChronicleAnimations.spring, value: strength.fraction)
                }
            }
            .frame(height: 4)

            Text(strength.label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(strength.color)
                .frame(width: 60, alignment: .trailing)
        }
    }
}
