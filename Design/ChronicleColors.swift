import SwiftUI

public enum ChronicleColors {

    // MARK: - Module accent colors
    public static let books          = Color(hex: "F59E0B")
    public static let entertainment  = Color(hex: "3B82F6")
    public static let journal        = Color(hex: "10B981")
    public static let habits         = Color(hex: "8B5CF6")
    public static let goals          = Color(hex: "EF4444")
    public static let focus          = Color(hex: "F97316")
    public static let social         = Color(hex: "EC4899")
    public static let brain          = Color(hex: "06B6D4")
    public static let gamification   = Color(hex: "FBBF24")

    // MARK: - User accent presets
    public enum Accent: String, CaseIterable, Identifiable {
        case chronicle = "chronicle"
        case aurora    = "aurora"
        case nova      = "nova"
        case ember     = "ember"
        case jade      = "jade"

        public var id: String { rawValue }

        public var color: Color {
            switch self {
            case .chronicle: return Color(hex: "6366F1")
            case .aurora:    return Color(hex: "8B5CF6")
            case .nova:      return Color(hex: "3B82F6")
            case .ember:     return Color(hex: "F97316")
            case .jade:      return Color(hex: "10B981")
            }
        }

        public var displayName: String {
            switch self {
            case .chronicle: return "Chronicle"
            case .aurora:    return "Aurora"
            case .nova:      return "Nova"
            case .ember:     return "Ember"
            case .jade:      return "Jade"
            }
        }
    }

    // MARK: - Module color lookup
    public static func module(for id: String) -> Color {
        switch id {
        case "books":         return books
        case "entertainment": return entertainment
        case "journal":       return journal
        case "habits":        return habits
        case "goals":         return goals
        case "focus":         return focus
        case "social":        return social
        case "brain":         return brain
        default:              return Color.primary
        }
    }

    public static func accent(for id: String) -> Color {
        Accent(rawValue: id)?.color ?? Accent.chronicle.color
    }

    // MARK: - Mood colors
    public static func mood(for intensity: Double) -> Color {
        switch intensity {
        case 0.8...: return Color(hex: "10B981")
        case 0.6...: return Color(hex: "3B82F6")
        case 0.4...: return Color(hex: "F59E0B")
        case 0.2...: return Color(hex: "F97316")
        default:     return Color(hex: "EF4444")
        }
    }
}
