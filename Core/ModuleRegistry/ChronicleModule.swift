import SwiftUI

typealias ModuleID = String

/// Every feature module conforms to this protocol.
/// Modules register themselves with ModuleRegistry at app startup.
protocol ChronicleModule: AnyObject {
    /// Unique stable identifier — never changes across versions.
    static var id: ModuleID { get }
    static var displayName: String { get }
    static var description: String { get }
    static var icon: String { get }              // SF Symbol
    static var accentColor: Color { get }

    /// Whether this module is toggled on by the user.
    var isEnabled: Bool { get set }

    /// Root view shown inside the Library tab segment.
    @MainActor func makeLibraryView() -> AnyView

    /// Quick-add sheet content triggered from the Capture FAB.
    @MainActor func makeCaptureView(dismiss: @escaping () -> Void) -> AnyView

    /// Contributes events to the unified Timeline for a given date.
    func timelineEvents(for date: Date) async -> [TimelineEvent]

    /// XP awarded when user performs key actions in this module.
    var xpPerAction: Int { get }
}

// MARK: - Default implementations
extension ChronicleModule {
    var xpPerAction: Int { 10 }
    static var description: String { "" }
}
