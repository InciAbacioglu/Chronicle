import ActivityKit
import Foundation

/// Starts, updates and ends the focus Live Activity. `FocusViewModel` calls it.
@MainActor
final class FocusActivityManager {

    static let shared = FocusActivityManager()
    private var current: Activity<FocusActivityAttributes>?
    private init() {}

    func start(type: String, title: String?, totalSeconds: Int, completedSessions: Int) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        endLeftovers()
        let state = FocusActivityAttributes.ContentState(
            sessionTitle: title ?? type,
            startDate: .now,
            endDate: .now.addingTimeInterval(TimeInterval(totalSeconds)),
            pausedRemaining: nil,
            completedSessions: completedSessions)
        current = try? Activity.request(
            attributes: FocusActivityAttributes(sessionType: type, totalSeconds: totalSeconds),
            content: .init(state: state, staleDate: state.endDate),
            pushType: nil)
    }

    func update(remainingSeconds: Int, isRunning: Bool) {
        guard let activity = current else { return }
        var state = activity.content.state
        state.endDate   = .now.addingTimeInterval(TimeInterval(remainingSeconds))
        state.startDate = state.endDate.addingTimeInterval(TimeInterval(-activity.attributes.totalSeconds))
        state.pausedRemaining = isRunning ? nil : remainingSeconds
        let id = activity.id
        Task { await Self.update(id: id, state: state) }
    }

    func end() {
        current = nil
        endLeftovers()
    }

    /// Also clears activities from a session that was cut short when the app was closed.
    private func endLeftovers() {
        let ids = Activity<FocusActivityAttributes>.activities.map(\.id)
        Task { await Self.end(ids: ids) }
    }

    nonisolated private static func update(id: String, state: FocusActivityAttributes.ContentState) async {
        for activity in Activity<FocusActivityAttributes>.activities where activity.id == id {
            await activity.update(.init(state: state, staleDate: state.isRunning ? state.endDate : nil))
        }
    }

    nonisolated private static func end(ids: [String]) async {
        for activity in Activity<FocusActivityAttributes>.activities where ids.contains(activity.id) {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
