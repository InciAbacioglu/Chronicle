import ActivityKit
import WidgetKit
import SwiftUI

// MARK: - Activity Attributes

struct FocusActivityAttributes: ActivityAttributes {

    public struct ContentState: Codable, Hashable {
        var remainingSeconds: Int
        var isRunning: Bool
        var sessionTitle: String
        var completedSessions: Int

        var remainingFormatted: String {
            let m = remainingSeconds / 60
            let s = remainingSeconds % 60
            return String(format: "%d:%02d", m, s)
        }

        var fraction: Double {
            guard totalSeconds > 0 else { return 0 }
            return 1 - (Double(remainingSeconds) / Double(totalSeconds))
        }

        var totalSeconds: Int = 1500  // default 25 min
    }

    var sessionType: String   // "Deep Work", "Pomodoro", etc.
    var startTime: Date
}

// MARK: - Live Activity Widget

struct FocusLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivityAttributes.self) { context in
            // Lock screen / banner
            FocusLockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        Image(systemName: "timer")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color(hex: "#F97316"))
                        Text(context.attributes.sessionType)
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.remainingFormatted)
                        .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(context.state.isRunning ? Color(hex: "#F97316") : .secondary)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 12) {
                        // Progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(hex: "#F97316").opacity(0.15))
                                Capsule()
                                    .fill(Color(hex: "#F97316"))
                                    .frame(width: geo.size.width * context.state.fraction)
                            }
                        }
                        .frame(height: 5)

                        // Sessions count
                        Label("\(context.state.completedSessions)", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.green)
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: "timer")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(hex: "#F97316"))
            } compactTrailing: {
                Text(context.state.remainingFormatted)
                    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(Color(hex: "#F97316"))
            } minimal: {
                Image(systemName: context.state.isRunning ? "timer" : "timer.circle")
                    .foregroundStyle(Color(hex: "#F97316"))
            }
            .keylineTint(Color(hex: "#F97316"))
        }
    }
}

// MARK: - Lock Screen View

private struct FocusLockScreenView: View {
    let context: ActivityViewContext<FocusActivityAttributes>

    private let accent = Color(hex: "#F97316")

    var body: some View {
        HStack(spacing: 16) {
            // Ring
            ZStack {
                Circle()
                    .stroke(accent.opacity(0.2), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: context.state.fraction)
                    .stroke(accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "timer")
                    .font(.system(size: 16))
                    .foregroundStyle(accent)
            }
            .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 4) {
                Text(context.attributes.sessionType)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(context.state.remainingFormatted)
                    .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(accent)
                Text(context.state.isRunning ? "Focus in progress…" : "Paused")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Completed sessions badges
            VStack(spacing: 4) {
                ForEach(0..<min(context.state.completedSessions, 4), id: \.self) { _ in
                    Circle()
                        .fill(.green)
                        .frame(width: 8, height: 8)
                }
            }
        }
        .padding(16)
        .activityBackgroundTint(Color(uiColor: .systemBackground))
        .activitySystemActionForegroundColor(accent)
    }
}

// MARK: - Live Activity Manager (call from FocusViewModel)

final class FocusActivityManager {

    static let shared = FocusActivityManager()
    private var currentActivity: Activity<FocusActivityAttributes>?

    private init() {}

    func start(type: String, totalSeconds: Int, title: String?) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let attributes = FocusActivityAttributes(sessionType: type, startTime: .now)
        let state = FocusActivityAttributes.ContentState(
            remainingSeconds: totalSeconds,
            isRunning: true,
            sessionTitle: title ?? type,
            completedSessions: 0,
            totalSeconds: totalSeconds
        )

        currentActivity = try? Activity.request(
            attributes: attributes,
            content: .init(state: state, staleDate: nil),
            pushType: nil
        )
    }

    func update(remainingSeconds: Int, isRunning: Bool, completedSessions: Int) {
        guard let activity = currentActivity else { return }
        let state = FocusActivityAttributes.ContentState(
            remainingSeconds: remainingSeconds,
            isRunning: isRunning,
            sessionTitle: activity.content.state.sessionTitle,
            completedSessions: completedSessions,
            totalSeconds: activity.content.state.totalSeconds
        )
        Task {
            await activity.update(.init(state: state, staleDate: nil))
        }
    }

    func end(completedSessions: Int) {
        guard let activity = currentActivity else { return }
        let state = FocusActivityAttributes.ContentState(
            remainingSeconds: 0,
            isRunning: false,
            sessionTitle: activity.content.state.sessionTitle,
            completedSessions: completedSessions,
            totalSeconds: activity.content.state.totalSeconds
        )
        Task {
            await activity.end(.init(state: state, staleDate: nil), dismissalPolicy: .after(.now + 5))
        }
        currentActivity = nil
    }
}
