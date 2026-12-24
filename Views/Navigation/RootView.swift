import SwiftUI

/// Application root. Handles auth gate, biometric lock, and main tab navigation.
struct RootView: View {

    @Environment(AppState.self) private var appState
    @State private var router = AppRouter()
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
        .environment(router)
        .onOpenURL { url in
            router.handle(deepLink: url)
        }
        .sheet(isPresented: $showCapture) {
            CaptureSheetView()
                .presentationDetents([.medium, .large])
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
                    .tag(AppState.Tab.timeline)

                LibraryView()
                    .tag(AppState.Tab.library)

                Color.clear   // placeholder for FAB slot
                    .tag(AppState.Tab.capture)

                SocialView()
                    .tag(AppState.Tab.social)

                MeView()
                    .tag(AppState.Tab.me)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))  // custom tab bar handles display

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
        }
        .ignoresSafeArea(edges: .bottom)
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
