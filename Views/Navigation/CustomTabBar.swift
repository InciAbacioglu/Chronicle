import SwiftUI

/// Floating pill-shaped custom tab bar.
/// Replaces the system TabBar for full design control.
struct CustomTabBar: View {

    @Binding var selectedTab: AppState.Tab
    var onCaptureTap: () -> Void

    @Namespace private var namespace
    @Environment(AppState.self) private var appState

    private let displayTabs: [AppState.Tab] = Features.social
        ? [.timeline, .library, .social, .me]
        : [.timeline, .library, .insights, .me]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(displayTabs, id: \.rawValue) { tab in
                if tab == displayTabs[2] {
                    // The capture button sits in the middle
                    captureFAB
                    tabItem(tab)
                } else {
                    tabItem(tab)
                }
            }
        }
        .padding(.horizontal, ChronicleSpacing.tabBarPadding)
        .padding(.vertical, 10)
        .background {
            Capsule()
                .fill(.ultraThickMaterial)
                .shadow(color: .black.opacity(0.18), radius: 20, y: 8)
                .overlay {
                    Capsule().stroke(.white.opacity(0.08), lineWidth: 1)
                }
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    // MARK: - Tab item
    @ViewBuilder
    private func tabItem(_ tab: AppState.Tab) -> some View {
        let isSelected = selectedTab == tab

        Button {
            if isSelected {
                // Double-tap pops to root
                ChronicleAnimations.selection()
            } else {
                ChronicleAnimations.selection()
                withAnimation(ChronicleAnimations.spring) {
                    selectedTab = tab
                }
            }
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(appState.accentColor.opacity(0.15))
                            .frame(width: 40, height: 30)
                            .matchedGeometryEffect(id: "tab-indicator", in: namespace)
                    }

                    Image(systemName: isSelected ? tab.selectedIcon : tab.icon)
                        .font(.system(size: 19, weight: isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? appState.accentColor : Color(uiColor: .tertiaryLabel))
                        .frame(width: 40, height: 30)
                        .scaleEffect(isSelected ? 1.05 : 1)
                }

                Text(tab.label)
                    .font(.system(size: 9.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? appState.accentColor : Color(uiColor: .tertiaryLabel))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Capture FAB
    private var captureFAB: some View {
        Button {
            ChronicleAnimations.impact(.medium)
            onCaptureTap()
        } label: {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [appState.accentColor, appState.accentColor.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 50, height: 50)
                    .shadow(color: appState.accentColor.opacity(0.45), radius: 10, y: 4)

                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityLabel("Capture")
        .frame(maxWidth: .infinity)
        .offset(y: -8)  // Lifts FAB above the tab bar
    }
}
