import SwiftUI

public enum ChronicleAnimations {

    // MARK: - Springs
    public static let spring      = Animation.spring(response: 0.35, dampingFraction: 0.75)
    public static let springLarge = Animation.spring(response: 0.45, dampingFraction: 0.82)
    public static let springBouncy = Animation.bouncy(duration: 0.4, extraBounce: 0.15)

    // MARK: - Easing
    public static let easeStandard = Animation.easeInOut(duration: 0.25)
    public static let easeQuick    = Animation.easeInOut(duration: 0.15)

    // MARK: - Haptics
    public static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    public static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }

    public static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
