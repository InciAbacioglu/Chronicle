import ActivityKit
import WidgetKit
import SwiftUI

struct FocusLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivityAttributes.self) { context in
            FocusLockScreenView(context: context)
                .widgetURL(URL(string: "chronicle://focus"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.sessionType, systemImage: "timer")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ChronicleColors.focus)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    FocusCountdown(state: context.state)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(ChronicleColors.focus)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    FocusProgress(context: context)
                }
            } compactLeading: {
                Image(systemName: "timer").foregroundStyle(ChronicleColors.focus)
            } compactTrailing: {
                FocusCountdown(state: context.state)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(ChronicleColors.focus)
                    .frame(maxWidth: 52)
            } minimal: {
                Image(systemName: context.state.isRunning ? "timer" : "pause.fill")
                    .foregroundStyle(ChronicleColors.focus)
            }
            .widgetURL(URL(string: "chronicle://focus"))
            .keylineTint(ChronicleColors.focus)
        }
    }
}

/// The system keeps this ticking, so the app doesn't have to send updates.
private struct FocusCountdown: View {
    let state: FocusActivityAttributes.ContentState

    var body: some View {
        if let left = state.pausedRemaining {
            Text(String(format: "%d:%02d", left / 60, left % 60)).monospacedDigit()
        } else {
            Text(timerInterval: state.startDate...state.endDate, countsDown: true)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct FocusProgress: View {
    let context: ActivityViewContext<FocusActivityAttributes>

    var body: some View {
        if let left = context.state.pausedRemaining {
            ProgressView(value: 1 - Double(left) / Double(max(1, context.attributes.totalSeconds)))
                .tint(ChronicleColors.focus)
        } else {
            ProgressView(timerInterval: context.state.startDate...context.state.endDate, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(ChronicleColors.focus)
        }
    }
}

private struct FocusLockScreenView: View {
    let context: ActivityViewContext<FocusActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.state.sessionTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                    Text(context.state.isRunning ? "Focus in progress" : "Paused")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                FocusCountdown(state: context.state)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(ChronicleColors.focus)
                    .frame(maxWidth: 120, alignment: .trailing)
            }
            FocusProgress(context: context)
        }
        .padding(16)
        .activityBackgroundTint(Color(uiColor: .systemBackground))
        .activitySystemActionForegroundColor(ChronicleColors.focus)
    }
}
