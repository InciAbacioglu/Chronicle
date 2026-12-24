import SwiftUI
import Observation

/// Single source of truth for global app state.
/// Injected via @Environment throughout the view hierarchy.
@Observable
final class AppState {

    // MARK: - Auth
    var isAuthenticated: Bool = false
    var currentUserID: String? = nil         // Firebase UID
    var biometricLockEnabled: Bool = false
    var isLocked: Bool = false

    // MARK: - Navigation
    var selectedTab: Tab = .timeline
    var showCapture: Bool = false

    // MARK: - Appearance
    var accentColorID: String = ChronicleColors.Accent.chronicle.rawValue
    var colorSchemePreference: ColorSchemePreference = .system

    // MARK: - Onboarding
    var hasCompletedOnboarding: Bool = false

    // MARK: - Notifications
    var pendingNotificationCount: Int = 0

    // MARK: - Level-Up celebration
    var showLevelUp: Bool = false
    var levelUpValue: Int = 0

    func triggerLevelUp(to level: Int) {
        levelUpValue = level
        showLevelUp  = true
    }

    // MARK: - Computed
    var accentColor: Color {
        ChronicleColors.accent(for: accentColorID)
    }

    var colorScheme: ColorScheme? {
        colorSchemePreference.scheme
    }

    // MARK: - Tabs
    enum Tab: Int, CaseIterable {
        case timeline  = 0
        case library   = 1
        case capture   = 2  // FAB — not a real tab, handled separately
        case social    = 3
        case me        = 4

        var icon: String {
            switch self {
            case .timeline: return "sparkles.rectangle.stack"
            case .library:  return "square.grid.2x2"
            case .capture:  return "plus"
            case .social:   return "bubble.left.and.bubble.right"
            case .me:       return "person.circle"
            }
        }

        var selectedIcon: String {
            switch self {
            case .timeline: return "sparkles.rectangle.stack.fill"
            case .library:  return "square.grid.2x2.fill"
            case .capture:  return "plus"
            case .social:   return "bubble.left.and.bubble.right.fill"
            case .me:       return "person.circle.fill"
            }
        }

        var label: String {
            switch self {
            case .timeline: return "Timeline"
            case .library:  return "Library"
            case .capture:  return ""
            case .social:   return "Social"
            case .me:       return "Me"
            }
        }
    }

    // MARK: - Persistence keys
    private enum Keys {
        static let accentColorID           = "chronicle.accentColorID"
        static let colorScheme             = "chronicle.colorScheme"
        static let biometricLock           = "chronicle.biometricLock"
        static let hasCompletedOnboarding  = "chronicle.onboarded"
    }

    init() {
        // Restore persisted preferences
        accentColorID           = UserDefaults.standard.string(forKey: Keys.accentColorID) ?? ChronicleColors.Accent.chronicle.rawValue
        hasCompletedOnboarding  = UserDefaults.standard.bool(forKey: Keys.hasCompletedOnboarding)
        biometricLockEnabled    = UserDefaults.standard.bool(forKey: Keys.biometricLock)
        let rawScheme           = UserDefaults.standard.string(forKey: Keys.colorScheme) ?? "system"
        colorSchemePreference   = ColorSchemePreference(rawValue: rawScheme) ?? .system
    }

    func savePreferences() {
        UserDefaults.standard.set(accentColorID, forKey: Keys.accentColorID)
        UserDefaults.standard.set(colorSchemePreference.rawValue, forKey: Keys.colorScheme)
        UserDefaults.standard.set(biometricLockEnabled, forKey: Keys.biometricLock)
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: Keys.hasCompletedOnboarding)
    }
}

// MARK: - Color Scheme Preference
enum ColorSchemePreference: String, CaseIterable, Identifiable {
    case system = "system"
    case light  = "light"
    case dark   = "dark"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max"
        case .dark:   return "moon"
        }
    }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}
