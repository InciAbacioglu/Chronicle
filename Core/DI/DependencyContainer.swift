import Foundation
import SwiftData

/// Lightweight dependency injection container.
/// Registered once at app launch, accessed via Environment.
@MainActor
final class DependencyContainer {

    static let shared = DependencyContainer()

    // MARK: - Services
    let authService: AuthServiceProtocol
    let biometricService: BiometricService

    // MARK: - Repositories  (set after ModelContainer is ready)
    private(set) var bookRepository: BookRepositoryProtocol!
    private(set) var entertainmentRepository: EntertainmentRepositoryProtocol!
    private(set) var journalRepository: JournalRepositoryProtocol!
    private(set) var habitRepository: HabitRepositoryProtocol!
    private(set) var goalRepository: GoalRepositoryProtocol!
    private(set) var focusRepository: FocusRepositoryProtocol!
    private(set) var brainRepository: BrainRepositoryProtocol!
    private(set) var timelineRepository: TimelineRepositoryProtocol!

    private init() {
        // Development: MockAuthService works without Firebase SDK.
        // Production: switch to FirebaseAuthService() after adding GoogleService-Info.plist
        //             and linking the Firebase SDK via XcodeGen / SPM.
        self.authService      = MockAuthService()
        self.biometricService = BiometricService()
    }

    /// Call from ChronicleApp once ModelContainer is available.
    func configure(modelContext: ModelContext) {
        bookRepository          = SwiftDataBookRepository(context: modelContext)
        entertainmentRepository = SwiftDataEntertainmentRepository(context: modelContext)
        journalRepository       = SwiftDataJournalRepository(context: modelContext)
        habitRepository         = SwiftDataHabitRepository(context: modelContext)
        goalRepository          = SwiftDataGoalRepository(context: modelContext)
        focusRepository         = SwiftDataFocusRepository(context: modelContext)
        brainRepository         = SwiftDataBrainRepository(context: modelContext)
        timelineRepository      = SwiftDataTimelineRepository(context: modelContext)
    }
}

// MARK: - Environment Key
import SwiftUI

private struct DependencyContainerKey: EnvironmentKey {
    static let defaultValue = DependencyContainer.shared
}

extension EnvironmentValues {
    var dependencies: DependencyContainer {
        get { self[DependencyContainerKey.self] }
        set { self[DependencyContainerKey.self] = newValue }
    }
}
