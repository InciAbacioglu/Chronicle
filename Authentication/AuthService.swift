import Foundation
import AuthenticationServices

// MARK: - Domain DTO
struct AuthUser: Equatable {
    let uid: String
    let email: String?
    let displayName: String?
    let photoURL: URL?
    let isEmailVerified: Bool
}

// MARK: - Errors
enum AuthError: LocalizedError {
    case invalidCredentials
    case emailAlreadyInUse
    case weakPassword
    case userNotFound
    case networkError
    case cancelled
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:  return "Incorrect email or password."
        case .emailAlreadyInUse:   return "An account with this email already exists."
        case .weakPassword:        return "Password must be at least 8 characters."
        case .userNotFound:        return "No account found with this email."
        case .networkError:        return "No internet connection. Please try again."
        case .cancelled:           return "Sign in was cancelled."
        case .unknown(let msg):    return msg
        }
    }
}

// MARK: - Protocol
protocol AuthServiceProtocol: AnyObject {
    var currentUser: AuthUser? { get }
    var isAuthenticated: Bool { get }

    func signInWithApple(credential: ASAuthorizationAppleIDCredential) async throws -> AuthUser
    func signIn(email: String, password: String) async throws -> AuthUser
    func signUp(email: String, password: String, displayName: String) async throws -> AuthUser
    func signOut() throws
    func resetPassword(email: String) async throws
    func deleteAccount() async throws
    func refreshToken() async throws
}

// MARK: - Firebase implementation (stub — wire up Firebase SDK tokens)
final class FirebaseAuthService: AuthServiceProtocol {

    private(set) var currentUser: AuthUser? = nil

    var isAuthenticated: Bool { currentUser != nil }

    func signIn(email: String, password: String) async throws -> AuthUser {
        // TODO: Auth.auth().signIn(withEmail: email, password: password)
        throw AuthError.unknown("Firebase SDK not yet linked. Add GoogleService-Info.plist and Firebase SPM dependency.")
    }

    func signUp(email: String, password: String, displayName: String) async throws -> AuthUser {
        // TODO: Auth.auth().createUser(withEmail: email, password: password)
        throw AuthError.unknown("Firebase SDK not yet linked.")
    }

    func signInWithApple(credential: ASAuthorizationAppleIDCredential) async throws -> AuthUser {
        // TODO: OAuthProvider.credential(withProviderID: "apple.com", ...)
        throw AuthError.unknown("Firebase SDK not yet linked.")
    }

    func signOut() throws {
        // TODO: try Auth.auth().signOut()
        currentUser = nil
    }

    func resetPassword(email: String) async throws {
        // TODO: Auth.auth().sendPasswordReset(withEmail: email)
    }

    func deleteAccount() async throws {
        // TODO: Auth.auth().currentUser?.delete()
        currentUser = nil
    }

    func refreshToken() async throws {
        // TODO: Auto-handled by Firebase SDK
    }
}

// MARK: - Preview / Testing mock
final class MockAuthService: AuthServiceProtocol {
    var currentUser: AuthUser? = AuthUser(
        uid: "preview-uid",
        email: "alex@chronicle.app",
        displayName: "Alex Chen",
        photoURL: nil,
        isEmailVerified: true
    )

    var isAuthenticated: Bool { currentUser != nil }

    func signIn(email: String, password: String) async throws -> AuthUser { currentUser! }
    func signUp(email: String, password: String, displayName: String) async throws -> AuthUser { currentUser! }
    func signInWithApple(credential: ASAuthorizationAppleIDCredential) async throws -> AuthUser { currentUser! }
    func signOut() throws { currentUser = nil }
    func resetPassword(email: String) async throws {}
    func deleteAccount() async throws { currentUser = nil }
    func refreshToken() async throws {}
}
