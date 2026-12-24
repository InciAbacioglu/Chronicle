import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteConfirmation = false
    @State private var exportURL: URL? = nil
    @State private var showShareSheet = false
    @State private var isExporting = false

    var body: some View {
        NavigationStack {
            List {

                // MARK: - Appearance
                Section("Appearance") {
                    // Color scheme
                    Picker("Theme", selection: Bindable(appState).colorSchemePreference) {
                        ForEach(ColorSchemePreference.allCases) { pref in
                            Label(pref.label, systemImage: pref.icon).tag(pref)
                        }
                    }
                    .pickerStyle(.menu)

                    // Accent color
                    VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                        Text("Accent Color")
                            .font(ChronicleTypography.body)

                        HStack(spacing: ChronicleSpacing.m) {
                            ForEach(ChronicleColors.Accent.allCases) { accent in
                                Button {
                                    ChronicleAnimations.selection()
                                    withAnimation(ChronicleAnimations.spring) {
                                        appState.accentColorID = accent.rawValue
                                        appState.savePreferences()
                                    }
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(accent.color)
                                            .frame(width: 32, height: 32)

                                        if appState.accentColorID == accent.rawValue {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundStyle(.white)
                                        }
                                    }
                                }
                                .buttonStyle(ScaleButtonStyle())
                            }
                            Spacer()
                        }
                    }
                    .padding(.vertical, ChronicleSpacing.xs)
                }

                // MARK: - Privacy & Security
                Section("Privacy & Security") {
                    Toggle(isOn: Bindable(appState).biometricLockEnabled) {
                        Label {
                            Text("Biometric Lock")
                        } icon: {
                            Image(systemName: "faceid")
                                .foregroundStyle(appState.accentColor)
                        }
                    }
                    .onChange(of: appState.biometricLockEnabled) {
                        appState.savePreferences()
                    }

                    NavigationLink {
                        PrivacySettingsPlaceholder()
                    } label: {
                        Label {
                            Text("Privacy Controls")
                        } icon: {
                            Image(systemName: "hand.raised.fill")
                                .foregroundStyle(appState.accentColor)
                        }
                    }
                }

                // MARK: - Notifications
                Section("Notifications") {
                    NotificationPermissionRow()
                }

                // MARK: - Modules
                Section("Modules") {
                    NavigationLink {
                        ModuleSettingsPlaceholder()
                    } label: {
                        Label {
                            Text("Manage Modules")
                        } icon: {
                            Image(systemName: "square.grid.2x2.fill")
                                .foregroundStyle(appState.accentColor)
                        }
                    }
                }

                // MARK: - Data
                Section("Data") {
                    Button {
                        Task { await exportData() }
                    } label: {
                        HStack {
                            Label {
                                Text("Export My Data")
                            } icon: {
                                Image(systemName: "square.and.arrow.up.fill")
                                    .foregroundStyle(appState.accentColor)
                            }
                            Spacer()
                            if isExporting {
                                ProgressView().scaleEffect(0.8)
                            } else {
                                Text("JSON")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .foregroundStyle(.primary)
                    .sheet(isPresented: $showShareSheet) {
                        if let url = exportURL {
                            ShareSheet(items: [url])
                                .presentationDetents([.medium, .large])
                        }
                    }
                }

                // MARK: - Account
                Section("Account") {
                    Button {
                        // Sign out
                        withAnimation(ChronicleAnimations.springLarge) {
                            appState.isAuthenticated = false
                            appState.currentUserID   = nil
                        }
                        dismiss()
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(.orange)
                    }

                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete Account", systemImage: "trash.fill")
                    }
                }

                // MARK: - About
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                            .foregroundStyle(.secondary)
                    }
                    Link(destination: URL(string: "https://chronicle.app/privacy")!) {
                        Label("Privacy Policy", systemImage: "doc.text")
                    }
                    Link(destination: URL(string: "https://chronicle.app/terms")!) {
                        Label("Terms of Service", systemImage: "doc.plaintext")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "Delete Account",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Everything", role: .destructive) {
                    // TODO: Trigger full account + data deletion flow
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete your account and all data. This cannot be undone.")
            }
        }
    }

    // MARK: - Data Export
    private func exportData() async {
        isExporting = true
        defer { isExporting = false }

        // Fetch all major data types
        let books        = (try? context.fetch(FetchDescriptor<Book>())) ?? []
        let media        = (try? context.fetch(FetchDescriptor<MediaItem>())) ?? []
        let entries      = (try? context.fetch(FetchDescriptor<JournalEntry>())) ?? []
        let habits       = (try? context.fetch(FetchDescriptor<Habit>())) ?? []
        let goals        = (try? context.fetch(FetchDescriptor<Goal>())) ?? []
        let focusSess    = (try? context.fetch(FetchDescriptor<FocusSession>())) ?? []
        let brainItems   = (try? context.fetch(FetchDescriptor<BrainItem>())) ?? []

        let iso = ISO8601DateFormatter()
        // Helper: JSONSerialization can't handle Swift optionals — convert nil to NSNull
        func jsonValue<T>(_ optional: T?) -> Any { optional.map { $0 as Any } ?? NSNull() }

        let payload: [String: Any] = [
            "exportedAt": iso.string(from: .now),
            "app": "Chronicle",
            "version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
            "books": books.map { b -> [String: Any] in [
                "title": b.title,
                "authors": b.authors,
                "status": b.status,
                "currentPage": b.currentPage,
                "pageCount": jsonValue(b.pageCount),
                "rating": jsonValue(b.rating),
                "startedAt": jsonValue(b.startedAt.map { iso.string(from: $0) }),
                "finishedAt": jsonValue(b.finishedAt.map { iso.string(from: $0) })
            ] },
            "media": media.map { m -> [String: Any] in [
                "title": m.title,
                "type": m.type,
                "status": m.status,
                "rating": jsonValue(m.rating)
            ] },
            "journal": entries.map { e -> [String: Any] in [
                "date": iso.string(from: e.date),
                "mood": jsonValue(e.mood),
                "wordCount": e.wordCount,
                "isPrivate": e.isPrivate
            ] },
            "habits": habits.map { h -> [String: Any] in [
                "name": h.name,
                "streak": h.streak,
                "totalCompletions": h.totalCompletions
            ] },
            "goals": goals.map { g -> [String: Any] in [
                "title": g.title,
                "status": g.status,
                "progressValue": g.progressValue
            ] },
            "focus": focusSess.map { f -> [String: Any] in [
                "plannedDuration": f.plannedDuration,
                "actualDuration": f.actualDuration,
                "wasCompleted": f.wasCompleted,
                "startedAt": iso.string(from: f.startedAt)
            ] },
            "brain": brainItems.map { b -> [String: Any] in [
                "title": b.title,
                "type": b.type,
                "isPinned": b.isPinned
            ] }
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]) else { return }

        let fileName = "Chronicle_Export_\(iso.string(from: .now).prefix(10)).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try? data.write(to: url)

        await MainActor.run {
            exportURL    = url
            showShareSheet = true
        }
    }
}

// MARK: - Notification permission row
private struct NotificationPermissionRow: View {
    @Environment(AppState.self) private var appState
    @State private var isAuthorized = false
    @State private var isChecking  = true

    var body: some View {
        HStack {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Habit Reminders")
                    Text(isChecking ? "Checking…" : (isAuthorized ? "Enabled" : "Not enabled — tap to allow"))
                        .font(.system(size: 12))
                        .foregroundStyle(isAuthorized ? Color.secondary : Color.orange)
                }
            } icon: {
                Image(systemName: "bell.badge.fill")
                    .foregroundStyle(appState.accentColor)
            }

            Spacer()

            if !isAuthorized && !isChecking {
                Button("Enable") {
                    Task {
                        let granted = await HabitNotificationService.shared.requestPermission()
                        isAuthorized = granted
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .tint(appState.accentColor)
            }
        }
        .task {
            isAuthorized = await HabitNotificationService.shared.isAuthorized
            isChecking = false
        }
    }
}

// MARK: - Real Privacy Settings
struct PrivacySettingsPlaceholder: View {
    @Environment(AppState.self) private var appState
    @AppStorage("chronicle.defaultJournalPrivate")    private var defaultPrivate: Bool   = false
    @AppStorage("chronicle.hidePrivateFromTimeline")  private var hideFromTimeline: Bool = true
    @AppStorage("chronicle.analyticsEnabled")         private var analyticsEnabled: Bool = true

    var body: some View {
        List {
            Section {
                Toggle(isOn: $defaultPrivate) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Private entries by default")
                            Text("New journal entries start as private")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(appState.accentColor)
                    }
                }

                Toggle(isOn: $hideFromTimeline) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Hide private entries from Timeline")
                            Text("Private journal entries won't appear in the Timeline tab")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "eye.slash.fill")
                            .foregroundStyle(appState.accentColor)
                    }
                }
            } header: {
                Text("Journal Privacy")
            }

            Section {
                Toggle(isOn: $analyticsEnabled) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("In-app analytics")
                            Text("Anonymous usage data helps improve Chronicle. No personal data is shared.")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "chart.bar.fill")
                            .foregroundStyle(appState.accentColor)
                    }
                }
            } header: {
                Text("App Analytics")
            } footer: {
                Text("All your personal data stays on your device and in your private iCloud. Chronicle never sells or shares your data.")
            }

            Section("Data Storage") {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Local + iCloud")
                        Text("All data is stored on-device via SwiftData and synced privately through iCloud.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "icloud.fill")
                        .foregroundStyle(.blue)
                }

                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("End-to-end encryption (future)")
                        Text("Direct messages will be encrypted end-to-end when Firebase is enabled.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.green)
                }
            }
        }
        .navigationTitle("Privacy Controls")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Real Module Settings
struct ModuleSettingsPlaceholder: View {
    @Environment(AppState.self) private var appState
    @Environment(\.moduleRegistry) private var registry

    var body: some View {
        List {
            Section {
                ForEach(registry.modules, id: \.isEnabled) { module in
                    ModuleToggleRow(module: module)
                }
            } header: {
                Text("Feature Modules")
            } footer: {
                Text("Disabled modules are hidden from the Library and Capture sheet.")
            }
        }
        .navigationTitle("Modules")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ModuleToggleRow: View {
    let module: any ChronicleModule
    @Environment(AppState.self) private var appState
    @State private var isEnabled: Bool

    init(module: any ChronicleModule) {
        self.module = module
        _isEnabled = State(initialValue: module.isEnabled)
    }

    var body: some View {
        let modType = type(of: module)
        Toggle(isOn: $isEnabled) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(modType.displayName)
                        .font(.system(size: 15, weight: .medium))
                    Text(modType.description)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            } icon: {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(modType.accentColor)
                        .frame(width: 32, height: 32)
                    Image(systemName: modType.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .onChange(of: isEnabled) { _, newValue in
            ChronicleAnimations.selection()
            module.isEnabled = newValue
        }
    }
}

// MARK: - UIKit Share Sheet Bridge
import UIKit
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
