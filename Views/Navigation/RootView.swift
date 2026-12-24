import SwiftUI

/// Application root. Handles auth gate, biometric lock, and main tab navigation.
struct RootView: View {

    @Environment(AppState.self) private var appState
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var showCapture = false

    var body: some View {
        Group {
            if !appState.isAuthenticated {
                AuthView()
                    .transition(.opacity)
            } else if appState.isLocked {
                LockScreenView()
                    .transition(.opacity)
            } else if !appState.hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else {
                mainInterface
                    .transition(.opacity)
            }
        }
        .animation(ChronicleAnimations.springLarge, value: appState.isAuthenticated)
        .animation(ChronicleAnimations.springLarge, value: appState.isLocked)
        .animation(ChronicleAnimations.springLarge, value: appState.hasCompletedOnboarding)
        .overlay {
            // Keeps the app switcher picture from showing private content.
            if appState.biometricLockEnabled && scenePhase != .active && !appState.isLocked {
                Rectangle().fill(.regularMaterial).ignoresSafeArea()
            }
        }
        .onOpenURL { router.handle(deepLink: $0, appState: appState) }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                XPService.shared.appState = appState
                Persistence.refresh(context: context)
                router.consumePendingLink(appState: appState)
            case .background:
                if appState.biometricLockEnabled {
                    showCapture = false
                    appState.isLocked = true
                }
                WidgetSnapshotWriter.write(context: context)
            default:
                break
            }
        }
        .sheet(isPresented: $showCapture) {
            CaptureSheetView()
                .presentationDetents([.fraction(0.62), .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(ChronicleSpacing.largeRadius)
        }
    }

    // MARK: - Main tabbed interface
    @ViewBuilder
    private var mainInterface: some View {
        @Bindable var bindableState = appState

        ZStack(alignment: .bottom) {
            // Tab content
            TabView(selection: $bindableState.selectedTab) {
                TimelineView()
                    .toolbar(.hidden, for: .tabBar)
                    .tag(AppState.Tab.timeline)

                LibraryView()
                    .toolbar(.hidden, for: .tabBar)
                    .tag(AppState.Tab.library)

                if Features.social {
                    SocialView()
                        .toolbar(.hidden, for: .tabBar)
                        .tag(AppState.Tab.social)
                } else {
                    NavigationStack { InsightsView() }
                        .toolbar(.hidden, for: .tabBar)
                        .tag(AppState.Tab.insights)
                }

                MeView()
                    .toolbar(.hidden, for: .tabBar)
                    .tag(AppState.Tab.me)
            }

            // Custom floating tab bar
            VStack(spacing: 0) {
                Spacer()
                CustomTabBar(
                    selectedTab: $bindableState.selectedTab,
                    onCaptureTap: { showCapture = true }
                )
                .padding(.bottom, 20)
            }
            .ignoresSafeArea(edges: .bottom)
            .ignoresSafeArea(.keyboard)
        }
        .levelUpOverlay(level: appState.levelUpValue, isPresented: Bindable(appState).showLevelUp)
    }
}

// MARK: - Biometric Lock Screen
private struct LockScreenView: View {
    @Environment(AppState.self) private var appState
    private let biometric = BiometricService()

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()

            VStack(spacing: ChronicleSpacing.xl3) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(.secondary)

                VStack(spacing: ChronicleSpacing.s) {
                    Text("Chronicle is Locked")
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                    Text("Use \(biometric.biometricLabel) to unlock.")
                        .foregroundStyle(.secondary)
                }

                Button {
                    Task {
                        let ok = await biometric.authenticate()
                        if ok {
                            withAnimation(ChronicleAnimations.springLarge) {
                                appState.isLocked = false
                            }
                        }
                    }
                } label: {
                    Label("Unlock with \(biometric.biometricLabel)", systemImage: biometric.biometricIcon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, ChronicleSpacing.xl3)
                        .padding(.vertical, ChronicleSpacing.m)
                        .background(appState.accentColor, in: Capsule())
                }
                .buttonStyle(ScaleButtonStyle())
            }
        }
        .task { await unlock() }
    }

    private func unlock() async {
        let ok = await biometric.authenticate()
        if ok {
            withAnimation(ChronicleAnimations.springLarge) {
                appState.isLocked = false
            }
        }
    }
}
