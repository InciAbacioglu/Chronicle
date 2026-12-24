import SwiftUI
import Observation

/// Central registry for all Chronicle feature modules.
/// Modules register at startup; UI queries the registry for enabled modules.
@Observable
@MainActor
final class ModuleRegistry {

    static let shared = ModuleRegistry()

    private(set) var modules: [any ChronicleModule] = []

    private init() {}

    // MARK: - Registration

    func register(_ module: any ChronicleModule) {
        guard !modules.contains(where: { type(of: $0).id == type(of: module).id }) else { return }
        modules.append(module)
    }

    func registerDefaults() {
        // Ordered as they appear in the UI
        register(BooksModule())
        register(EntertainmentModule())
        register(JournalModule())
        register(HabitsModule())
        register(GoalsModule())
        register(FocusModule())
        register(SecondBrainModule())
    }

    // MARK: - Queries

    var enabledModules: [any ChronicleModule] {
        modules.filter(\.isEnabled)
    }

    func module(for id: ModuleID) -> (any ChronicleModule)? {
        modules.first { type(of: $0).id == id }
    }

    // MARK: - Timeline aggregation

    func timelineEvents(for date: Date) async -> [TimelineEvent] {
        await withTaskGroup(of: [TimelineEvent].self) { group in
            for module in enabledModules {
                group.addTask { await module.timelineEvents(for: date) }
            }
            var result: [TimelineEvent] = []
            for await events in group { result.append(contentsOf: events) }
            return result.sorted { $0.date > $1.date }
        }
    }
}

// MARK: - Environment Key
private struct ModuleRegistryKey: EnvironmentKey {
    @MainActor static let defaultValue = ModuleRegistry.shared
}

extension EnvironmentValues {
    var moduleRegistry: ModuleRegistry {
        get { self[ModuleRegistryKey.self] }
        set { self[ModuleRegistryKey.self] = newValue }
    }
}
