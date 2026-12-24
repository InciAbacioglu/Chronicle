import ActivityKit
import Foundation

/// Shared by the app, which starts the Live Activity, and the widget extension, which draws it.
struct FocusActivityAttributes: ActivityAttributes {

    struct ContentState: Codable, Hashable {
        var sessionTitle: String
        /// While running, the system counts down to `endDate` by itself, even with the app closed.
        var startDate: Date
        var endDate: Date
        /// Set while paused.
        var pausedRemaining: Int?
        var completedSessions: Int

        var isRunning: Bool { pausedRemaining == nil }
    }

    var sessionType: String
    var totalSeconds: Int
}
