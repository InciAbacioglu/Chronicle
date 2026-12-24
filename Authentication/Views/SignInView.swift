import SwiftUI
import AuthenticationServices

struct SignInView: View {
    @Bindable var viewModel: AuthViewModel
    @FocusState private var focus: Field?

    enum Field { case email, password }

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

                    Text("Welcome back")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Sign in to continue your journey.")
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.white.opacity(0.55))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, ChronicleSpacing.xl4)
                .padding(.bottom, ChronicleSpacing.xl3)

                // Form
                VStack(spacing: ChronicleSpacing.m) {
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

                    ChronicleTextField(
                        placeholder: "Password",
                        text: $viewModel.password,
                        icon: "lock",
                        isSecure: true,
                        textContentType: .password
                    )
                    .focused($focus, equals: .password)
                    .submitLabel(.done)
                    .onSubmit { Task { await viewModel.signIn() } }

                    HStack {
                        Spacer()
                        Button("Forgot password?") {
                            viewModel.screen = .forgotPassword
                        }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                    }
                }
                .padding(.bottom, ChronicleSpacing.xl2)

                // Sign in button
                PrimaryButton("Sign In", isLoading: viewModel.isLoading) {
                    Task { await viewModel.signIn() }
                }
                .disabled(!viewModel.isSignInValid)
                .padding(.bottom, ChronicleSpacing.xl2)

                // Divider
                DividerWithLabel("or continue with")
                    .padding(.bottom, ChronicleSpacing.xl2)

                // Apple Sign-In
                AppleSignInButton { result in
                    Task { await viewModel.handleAppleSignIn(result) }
                }

                Spacer().frame(height: ChronicleSpacing.xl4)

                // Sign up link
                HStack(spacing: ChronicleSpacing.xs) {
                    Text("Don't have an account?")
                        .foregroundStyle(.white.opacity(0.5))
                    Button("Sign up") {
                        viewModel.clearForm()
                        viewModel.screen = .signUp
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
        .onAppear { focus = .email }
    }
}

// MARK: - Forgot Password
struct ForgotPasswordView: View {
    @Bindable var viewModel: AuthViewModel
    @State private var sent = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                viewModel.screen = .signIn
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.top, ChronicleSpacing.xl4)
            .padding(.bottom, ChronicleSpacing.xl)

            Text("Reset Password")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.bottom, ChronicleSpacing.s)

            Text("Enter your email and we'll send a reset link.")
                .font(ChronicleTypography.subheadline)
                .foregroundStyle(.white.opacity(0.55))
                .padding(.bottom, ChronicleSpacing.xl3)

            ChronicleTextField(
                placeholder: "Email address",
                text: $viewModel.email,
                icon: "envelope",
                keyboardType: .emailAddress,
                textContentType: .emailAddress
            )
            .padding(.bottom, ChronicleSpacing.xl2)

            if sent {
                HStack(spacing: ChronicleSpacing.s) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("Reset link sent! Check your inbox.")
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                }
                .padding(.bottom, ChronicleSpacing.l)
            }

            PrimaryButton("Send Reset Link", isLoading: viewModel.isLoading) {
                Task {
                    await viewModel.resetPassword()
                    sent = true
                }
            }
            .disabled(viewModel.email.isBlank)

            Spacer()
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }
}
