import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var showEraseConfirmation = false
    @State private var showImporter = false
    @State private var errorMessage: String?
    private let biometrics = BiometricService()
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
                    .onChange(of: appState.colorSchemePreference) { appState.savePreferences() }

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
                    Toggle(isOn: Binding(
                        get: { appState.biometricLockEnabled },
                        set: { setLock($0) }
                    )) {
                        Label {
                            Text("Lock with \(biometrics.biometricLabel)")
                        } icon: {
                            Image(systemName: biometrics.biometricIcon)
                                .foregroundStyle(appState.accentColor)
                        }
                    }
                    .disabled(!biometrics.isAvailable && !appState.biometricLockEnabled)

                    NavigationLink {
                        PrivacySettingsView()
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
                        ModuleSettingsView()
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
                                Text("Back Up My Data")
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

                Section {
                    Button { showImporter = true } label: {
                        Label("Restore a Backup", systemImage: "square.and.arrow.down.fill")
                    }
                    Button(role: .destructive) { showEraseConfirmation = true } label: {
                        Label("Erase All Data", systemImage: "trash.fill")
                            .foregroundStyle(.red)
                    }
                } footer: {
                    Text("Your data is only on this iPhone. Save a backup before you change phones or delete the app.")
                }

                // MARK: - About
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                            .foregroundStyle(.secondary)
                    }
                    if let url = URL(string: "https://github.com/InciAbacioglu/Chronicle/blob/main/PRIVACY.md") {
                        Link(destination: url) {
                            Label("Privacy Policy", systemImage: "doc.text")
                        }
                    }
                    NavigationLink("Data Sources") { DataSourcesView() }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Erase everything?", isPresented: $showEraseConfirmation, titleVisibility: .visible) {
                Button("Erase All Data", role: .destructive) { eraseAll() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Every book, entry, habit, goal and note on this iPhone will be deleted. This can't be undone.")
            }
            .alert("Something went wrong", isPresented: Binding(
                get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .restoresBackup(isPresented: $showImporter) { dismiss() }
        }
    }

    // MARK: - Lock
    private func setLock(_ on: Bool) {
        // Ask first, so nobody locks themselves out or turns the lock off for someone else.
        Task {
            guard await biometrics.authenticate(reason: on ? "Turn on the lock" : "Turn off the lock") else { return }
            appState.biometricLockEnabled = on
            appState.savePreferences()
        }
    }

    // MARK: - Erase
    private func eraseAll() {
        do {
            try Persistence.eraseAll(context: context)
            Task { await HabitNotificationService.shared.cancelAll() }
            dismiss()
            appState.reset()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Backup
    private func exportData() async {
        isExporting = true
        defer { isExporting = false }
        do {
            exportURL = try BackupService.writeFile(context: context)
            showShareSheet = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Restoring a backup
extension View {
    func restoresBackup(isPresented: Binding<Bool>, onRestored: @escaping () -> Void) -> some View {
        modifier(RestoreBackupModifier(isPresented: isPresented, onRestored: onRestored))
    }
}

private struct RestoreBackupModifier: ViewModifier {
    @Binding var isPresented: Bool
    let onRestored: () -> Void
    @Environment(\.modelContext) private var context
    @State private var pending: BackupService.Backup?
    @State private var errorMessage: String?

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $isPresented, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get()
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    let backup = try BackupService.read(Data(contentsOf: url))
                    // Nothing to lose on a fresh install, so there is nothing to ask.
                    if context.userProfile == nil { restore(backup) } else { pending = backup }
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
            .alert("Replace everything?", isPresented: Binding(
                get: { pending != nil }, set: { if !$0 { pending = nil } }
            ), presenting: pending) { backup in
                Button("Replace", role: .destructive) { restore(backup) }
                Button("Cancel", role: .cancel) {}
            } message: { backup in
                Text("Everything in the app now will be replaced by the backup from \(backup.exportedAt.formatted(date: .abbreviated, time: .shortened)).")
            }
            .alert("Couldn't restore", isPresented: Binding(
                get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
    }

    private func restore(_ backup: BackupService.Backup) {
        do {
            try BackupService.restore(backup, context: context)
            Task {
                await HabitNotificationService.shared.cancelAll()
                let habits = (try? context.fetch(FetchDescriptor<Habit>())) ?? []
                await HabitNotificationService.shared.scheduleAll(habits: habits)
            }
            onRestored()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Where search results come from
private struct DataSourcesView: View {
    var body: some View {
        List {
            Section {
                source("Open Library", "Books", "https://openlibrary.org")
                source("TVmaze", "Series (CC BY-SA)", "https://www.tvmaze.com")
                source("Wikipedia", "Films (CC BY-SA)", "https://en.wikipedia.org")
                source("AniList", "Anime", "https://anilist.co")
                if TMDBService.shared.isConfigured {
                    source("TMDB", "Films and series", "https://www.themoviedb.org")
                }
            } footer: {
                Text(TMDBService.shared.isConfigured
                     ? "Only the words you search for are sent. This product uses the TMDB API but is not endorsed or certified by TMDB."
                     : "Only the words you search for are sent.")
            }
        }
        .navigationTitle("Data Sources")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func source(_ name: String, _ what: String, _ address: String) -> some View {
        if let url = URL(string: address) {
            Link(destination: url) { LabeledContent(name, value: what) }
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

// MARK: - Privacy Settings
struct PrivacySettingsView: View {
    @Environment(AppState.self) private var appState
    @AppStorage(JournalViewModel.privateByDefaultKey) private var defaultPrivate: Bool   = false
    @AppStorage("chronicle.hidePrivateFromTimeline")  private var hideFromTimeline: Bool = true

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

            Section("Your data") {
                Label("Everything is stored on this iPhone. There is no account and no server.", systemImage: "iphone")
                Label("Chronicle collects no usage data.", systemImage: "chart.bar.xaxis")
                Label("When you search for a book, film or series, only the search words are sent.", systemImage: "magnifyingglass")
            }
            .font(.system(size: 14))
        }
        .navigationTitle("Privacy Controls")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Module Settings
struct ModuleSettingsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        List {
            Section {
                ForEach(LibrarySegment.allCases) { segment in
                    let isOn = appState.enabledSegments.contains(segment)
                    Toggle(isOn: Binding(
                        get: { isOn },
                        set: { appState.setModule(segment, enabled: $0) }
                    )) {
                        Label {
                            Text(segment.label)
                        } icon: {
                            Image(systemName: segment.icon).foregroundStyle(segment.color)
                        }
                    }
                    .disabled(isOn && appState.enabledSegments.count == 1)
                }
            } footer: {
                Text("A module you turn off disappears from the Library and the Capture sheet. Its data is kept.")
            }
        }
        .navigationTitle("Modules")
        .navigationBarTitleDisplayMode(.inline)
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
