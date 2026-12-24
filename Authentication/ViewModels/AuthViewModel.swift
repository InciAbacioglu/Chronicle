import SwiftUI
import AuthenticationServices
import Observation

@Observable
@MainActor
final class AuthViewModel {

    enum AuthScreen {
        case landing, signIn, signUp, forgotPassword
    }

    // MARK: - State
    var screen: AuthScreen = .landing
    var email: String = ""
    var password: String = ""
    var confirmPassword: String = ""
    var displayName: String = ""
    var isLoading: Bool = false
    var errorMessage: String? = nil
    var showError: Bool = false

    // MARK: - Dependencies
    private let authService: AuthServiceProtocol
    var onAuthenticated: ((AuthUser) -> Void)?

    init(authService: AuthServiceProtocol = DependencyContainer.shared.authService) {
        self.authService = authService
    }

    // MARK: - Validation
    var isSignInValid: Bool {
        !email.isBlank && !password.isBlank && email.isValidEmail
    }

    var isSignUpValid: Bool {
        !displayName.isBlank &&
        email.isValidEmail &&
        password.count >= 8 &&
        password == confirmPassword
    }

    var passwordStrength: PasswordStrength {
        PasswordStrength.evaluate(password)
    }

    // MARK: - Actions
    func signIn() async {
        guard isSignInValid else { return }
        isLoading = true
        errorMessage = nil
        do {
            let user = try await authService.signIn(email: email, password: password)
            ChronicleAnimations.notification(.success)
            onAuthenticated?(user)
        } catch let error as AuthError {
            setError(error.localizedDescription)
        } catch {
            setError(error.localizedDescription)
        }
        isLoading = false
    }

    func signUp() async {
        guard isSignUpValid else { return }
        isLoading = true
        errorMessage = nil
        do {
            let user = try await authService.signUp(
                email: email,
                password: password,
                displayName: displayName
            )
            ChronicleAnimations.notification(.success)
            onAuthenticated?(user)
        } catch let error as AuthError {
            setError(error.localizedDescription)
        } catch {
            setError(error.localizedDescription)
        }
        isLoading = false
    }

    func resetPassword() async {
        guard email.isValidEmail else {
            setError("Please enter a valid email address.")
            return
        }
        isLoading = true
        do {
            try await authService.resetPassword(email: email)
            screen = .signIn
        } catch {
            setError(error.localizedDescription)
        }
        isLoading = false
    }

    func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) async {
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential else { return }
            isLoading = true
            do {
                let user = try await authService.signInWithApple(credential: credential)
                ChronicleAnimations.notification(.success)
                onAuthenticated?(user)
            } catch {
                setError(error.localizedDescription)
            }
            isLoading = false
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code != .canceled {
                setError(error.localizedDescription)
            }
        }
    }

    func clearForm() {
        email = ""
        password = ""
        confirmPassword = ""
        displayName = ""
        errorMessage = nil
    }

    private func setError(_ message: String) {
        errorMessage = message
        showError = true
        ChronicleAnimations.notification(.error)
    }
}

// MARK: - Password strength indicator
enum PasswordStrength: Int {
    case empty = 0, weak = 1, fair = 2, strong = 3, veryStrong = 4

    static func evaluate(_ password: String) -> PasswordStrength {
        guard !password.isEmpty else { return .empty }
        var score = 0
        if password.count >= 8  { score += 1 }
        if password.count >= 12 { score += 1 }
        if password.range(of: "[A-Z]", options: .regularExpression) != nil { score += 1 }
        if password.range(of: "[0-9]", options: .regularExpression) != nil { score += 1 }
        if password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil { score += 1 }
        switch score {
        case 0...1: return .weak
        case 2:     return .fair
        case 3:     return .strong
        default:    return .veryStrong
        }
    }

    var label: String {
        switch self {
        case .empty:     return ""
        case .weak:      return "Weak"
        case .fair:      return "Fair"
        case .strong:    return "Strong"
        case .veryStrong: return "Very Strong"
        }
    }

    var color: Color {
        switch self {
        case .empty:     return .clear
        case .weak:      return .red
        case .fair:      return .orange
        case .strong:    return .green
        case .veryStrong: return Color(hex: "10B981")
        }
    }

    var fraction: Double {
        Double(rawValue) / 4.0
    }
}
