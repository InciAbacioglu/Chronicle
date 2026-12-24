import SwiftUI

/// Full-width, high-emphasis action button.
struct PrimaryButton: View {
    let label: String
    var isLoading: Bool = false
    var style: Style = .filled
    let action: () -> Void

    enum Style { case filled, tinted }

    init(_ label: String, isLoading: Bool = false, style: Style = .filled, action: @escaping () -> Void) {
        self.label     = label
        self.isLoading = isLoading
        self.style     = style
        self.action    = action
    }

    @Environment(AppState.self) private var appState
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: {
            ChronicleAnimations.impact(.medium)
            action()
        }) {
            ZStack {
                if isLoading {
                    ProgressView()
                        .tint(style == .filled ? .white : appState.accentColor)
                        .scaleEffect(0.9)
                } else {
                    Text(label)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(style == .filled ? .white : appState.accentColor)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .disabled(isLoading)
        .opacity(isEnabled ? 1 : 0.4)
        .buttonStyle(ScaleButtonStyle())
    }

    @ViewBuilder
    private var background: some View {
        switch style {
        case .filled:
            LinearGradient(
                colors: [appState.accentColor, appState.accentColor.opacity(0.8)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .tinted:
            appState.accentColor.opacity(0.12)
        }
    }
}

/// Reduced-emphasis action button.
struct SecondaryButton: View {
    let label: String
    let action: () -> Void

    init(_ label: String, action: @escaping () -> Void) {
        self.label  = label
        self.action = action
    }

    var body: some View {
        Button(action: {
            ChronicleAnimations.impact(.light)
            action()
        }) {
            Text(label)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

/// Press-to-scale button style — used across all interactive elements.
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(ChronicleAnimations.spring, value: configuration.isPressed)
    }
}
