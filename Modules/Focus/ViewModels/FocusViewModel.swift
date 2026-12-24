import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class FocusViewModel {

    // MARK: - Session state
    var sessionTitle: String = ""
    var focusType: FocusType = .pomodoro
    var customDuration: Int  = 25        // minutes
    var phase: SessionPhase  = .idle
    var elapsed: Int         = 0         // seconds
    var breakCount: Int      = 0

    // MARK: - Timer
    private var timer: Timer? = nil
    private var activeSession: FocusSession? = nil

    // MARK: - History
    var sessions: [FocusSession] = []
    var isLoadingHistory = false

    enum SessionPhase: Equatable {
        case idle
        case focusing
        case paused
        case onBreak
        case completed
    }

    // MARK: - Computed
    var plannedDuration: Int {
        focusType == .custom ? customDuration * 60 : focusType.defaultDuration
    }

    var remaining: Int { max(0, plannedDuration - elapsed) }

    var remainingFormatted: String {
        let m = remaining / 60
        let s = remaining % 60
        return String(format: "%02d:%02d", m, s)
    }

    var progressFraction: Double {
        guard plannedDuration > 0 else { return 0 }
        return Double(elapsed) / Double(plannedDuration)
    }

    var isRunning: Bool { phase == .focusing }

    // MARK: - Start
    func start(context: ModelContext) {
        let session          = FocusSession(type: focusType, plannedDuration: plannedDuration, title: sessionTitle.isBlank ? nil : sessionTitle)
        context.insert(session)
        try? context.save()
        activeSession = session

        phase   = .focusing
        elapsed = 0

        // Start Live Activity
        FocusActivityManager.shared.start(
            type: focusType.label,
            totalSeconds: plannedDuration,
            title: sessionTitle.isBlank ? nil : sessionTitle
        )

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick(context: context)
            }
        }
        RunLoop.main.add(timer!, forMode: .common)
        ChronicleAnimations.impact(.medium)
    }

    // MARK: - Tick
    private func tick(context: ModelContext) {
        guard phase == .focusing else { return }
        elapsed += 1
        activeSession?.actualDuration = elapsed

        if elapsed >= plannedDuration {
            complete(context: context)
        } else {
            // Update Live Activity every 15 seconds to reduce battery drain
            if elapsed % 15 == 0 {
                FocusActivityManager.shared.update(
                    remainingSeconds: remaining,
                    isRunning: true,
                    completedSessions: totalSessions
                )
            }
        }
    }

    // MARK: - Pause / Resume
    func togglePause() {
        if phase == .focusing {
            phase = .paused
            timer?.invalidate()
            timer = nil
            ChronicleAnimations.impact(.light)
        } else if phase == .paused {
            phase = .focusing
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    if let context = self?.activeSession?.modelContext {
                        self?.tick(context: context)
                    }
                }
            }
            RunLoop.main.add(timer!, forMode: .common)
        }
    }

    // MARK: - Stop early
    func stop(context: ModelContext) {
        timer?.invalidate()
        timer = nil

        if let session = activeSession {
            session.actualDuration = elapsed
            session.wasCompleted   = false
            session.endedAt        = .now
            try? context.save()
        }

        activeSession = nil
        phase         = .idle
        elapsed       = 0
        loadHistory(context: context)
        FocusActivityManager.shared.end(completedSessions: totalSessions)
        ChronicleAnimations.impact(.light)
    }

    // MARK: - Complete
    func complete(context: ModelContext) {
        timer?.invalidate()
        timer = nil

        if let session = activeSession {
            session.actualDuration = elapsed
            session.wasCompleted   = true
            session.endedAt        = .now
            try? context.save()

            // Timeline event
            let event = TimelineEvent(
                sourceModuleID: "focus",
                sourceEntityID: session.id,
                eventType: .focusSession,
                title: "\(focusType.label) session completed",
                subtitle: "\(plannedDuration / 60) minutes"
            )
            if let ctx = session.modelContext { ctx.insert(event); try? ctx.save() }
        }

        phase = .completed
        ChronicleAnimations.notification(.success)
        activeSession = nil
        loadHistory(context: context)

        // Award XP based on duration
        if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
            let xpAward: XPAward = plannedDuration >= 90*60 ? .focusSession90min
                                 : plannedDuration >= 50*60 ? .focusSession50min
                                 : .focusSession25min
            XPService.shared.award(xpAward, to: profile, context: context)
            XPService.shared.checkFocusAchievements(
                totalHours: weekFocusHours,
                profile: profile, context: context
            )
        }

        // Track daily quest progress
        DailyQuestService.shared.trackProgress(type: "focus_session", context: context)
        if plannedDuration >= 50 * 60 {
            DailyQuestService.shared.trackProgress(type: "long_focus", context: context)
        }
        // Perfect day check
        XPService.shared.checkPerfectDay(context: context)

        // End Live Activity
        FocusActivityManager.shared.end(completedSessions: totalSessions)
    }

    // MARK: - Load history
    func loadHistory(context: ModelContext) {
        do {
            sessions = try context.fetch(
                FetchDescriptor<FocusSession>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
            )
        } catch { print("Focus history error:", error) }
    }

    // MARK: - Stats
    var todayFocusMinutes: Int {
        let todayStart = Date.now.startOfDay
        return sessions
            .filter { $0.startedAt >= todayStart && $0.wasCompleted }
            .reduce(0) { $0 + $1.actualDuration } / 60
    }

    var weekFocusHours: Double {
        let weekStart = Calendar.current.date(byAdding: .day, value: -7, to: Date.now)!
        return Double(sessions
            .filter { $0.startedAt >= weekStart && $0.wasCompleted }
            .reduce(0) { $0 + $1.actualDuration }) / 3600
    }

    var totalSessions: Int { sessions.filter(\.wasCompleted).count }
}
