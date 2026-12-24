import SwiftUI

/// The universal card container — glassmorphism, contextual module tint.
struct ChronicleCard<Content: View>: View {
    let content: Content
    var padding: CGFloat = ChronicleSpacing.cardPadding
    var moduleColor: Color? = nil
    var style: Style = .material

    enum Style { case material, flat, elevated }

    init(
        padding: CGFloat = ChronicleSpacing.cardPadding,
        moduleColor: Color? = nil,
        style: Style = .material,
        @ViewBuilder content: () -> Content
    ) {
        self.padding     = padding
        self.moduleColor = moduleColor
        self.style       = style
        self.content     = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background { cardBackground }
            .clipShape(RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
            .overlay {
                if let tint = moduleColor {
                    RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous)
                        .stroke(tint.opacity(0.18), lineWidth: 1)
                }
            }
            .shadow(color: shadowColor, radius: shadowRadius, y: shadowY)
    }

    @ViewBuilder
    private var cardBackground: some View {
        switch style {
        case .material:
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                if let tint = moduleColor {
                    Rectangle().fill(tint.opacity(0.04))
                }
            }
        case .flat:
            Color(uiColor: .secondarySystemBackground)
        case .elevated:
            Color(uiColor: .systemBackground)
        }
    }

    private var shadowColor: Color {
        moduleColor?.opacity(0.08) ?? .black.opacity(0.06)
    }

    private var shadowRadius: CGFloat { style == .elevated ? 12 : 4 }
    private var shadowY:      CGFloat { style == .elevated ? 6  : 2 }
}

// MARK: - Module-tinted card convenience
extension ChronicleCard {
    static func books(@ViewBuilder content: () -> Content) -> ChronicleCard {
        ChronicleCard(moduleColor: ChronicleColors.books, content: content)
    }
    static func entertainment(@ViewBuilder content: () -> Content) -> ChronicleCard {
        ChronicleCard(moduleColor: ChronicleColors.entertainment, content: content)
    }
    static func journal(@ViewBuilder content: () -> Content) -> ChronicleCard {
        ChronicleCard(moduleColor: ChronicleColors.journal, content: content)
    }
    static func habits(@ViewBuilder content: () -> Content) -> ChronicleCard {
        ChronicleCard(moduleColor: ChronicleColors.habits, content: content)
    }
}
