import Foundation

/// Services that may one day have more than one implementation.
@MainActor
final class DependencyContainer {

    static let shared = DependencyContainer()

    /// Only used when `Features.accounts` is on. Swap in a real implementation first:
    /// the mock accepts any email and password.
    let authService: AuthServiceProtocol = MockAuthService()
    let biometricService = BiometricService()

    private init() {}
}
