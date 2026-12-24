import SwiftUI

public enum ChronicleTypography {

    // MARK: - Display (SF Pro Display)
    public static let largeTitle  = Font.largeTitle
    public static let title       = Font.title
    public static let title2      = Font.title2
    public static let title3      = Font.title3

    // MARK: - Text (SF Pro Text)
    public static let headline    = Font.headline
    public static let subheadline = Font.subheadline
    public static let body        = Font.body
    public static let callout     = Font.callout
    public static let footnote    = Font.footnote
    public static let caption     = Font.caption
    public static let caption2    = Font.caption2

    // MARK: - Monospaced (SF Mono) — for stats, numbers
    public static let monoBody    = Font.body.monospaced()
    public static let monoCaption = Font.caption.monospaced()

    // MARK: - Stat numbers — tabular, bold
    public static func stat(size: CGFloat = 34) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
            .monospacedDigit()
    }

    public static func statSmall(size: CGFloat = 22) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
            .monospacedDigit()
    }
}

// MARK: - Text style convenience modifiers
extension Text {
    func chronicleDisplay() -> Text {
        self.font(.largeTitle).fontWeight(.bold)
    }

    func chronicleStat(size: CGFloat = 34) -> Text {
        self.font(ChronicleTypography.stat(size: size))
    }
}
