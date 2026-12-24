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
    private(set) var phase: SessionPhase = .idle
    private(set) var elapsed: Int = 0    // seconds

    // MARK: - Timer
    // The clock is worked out from dates, so it stays right while the app is in the background.
    private var timer: Timer?
    private var runningSince: Date?
    private var secondsBeforePause = 0
    private var activeSession: FocusSession?

    // MARK: - History
    var sessions: [FocusSession] = []

    enum SessionPhase: Equatable {
        case idle, focusing, paused, completed
    }

    // MARK: - Computed
    var plannedDuration: Int {
        activeSession?.plannedDuration ?? (focusType == .custom ? customDuration * 60 : focusType.defaultDuration)
    }

    var remaining: Int { max(0, plannedDuration - elapsed) }

    var remainingFormatted: String {
        String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    var progressFraction: Double {
        guard plannedDuration > 0 else { return 0 }
        return Double(elapsed) / Double(plannedDuration)
    }

    /// Picks the mode that matches a length asked for by Siri, a link or the capture sheet.
    func configure(minutes: Int, type: FocusType) {
        if type != .custom && type.defaultDuration == minutes * 60 {
            focusType = type
        } else {
            focusType = .custom
            customDuration = minutes
        }
    }

    // MARK: - Start
    func start(context: ModelContext, now: Date = .now) {
        guard activeSession == nil else { return }
        let title   = sessionTitle.isBlank ? nil : sessionTitle
        let session = FocusSession(type: focusType, plannedDuration: plannedDuration, title: title)
        session.startedAt = now
        context.insert(session)
        try? context.save()

        activeSession = session
        elapsed = 0
        secondsBeforePause = 0
        runningSince = now
        phase = .focusing

        FocusActivityManager.shared.start(
            type: focusType.label, title: title, totalSeconds: plannedDuration, completedSessions: totalSessions)
        HabitNotificationService.shared.scheduleFocusEnd(in: plannedDuration, label: focusType.label)
        startTimer(context: context)
        ChronicleAnimations.impact(.medium)
    }

    private func startTimer(context: ModelContext) {
        timer?.invalidate()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick(context: context) }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func tick(context: ModelContext, now: Date = .now) {
        guard phase == .focusing, let since = runningSince else { return }
        elapsed = min(plannedDuration, secondsBeforePause + Int(now.timeIntervalSince(since)))
        if elapsed >= plannedDuration { complete(context: context) }
    }

    // MARK: - Pause / Resume
    func togglePause(context: ModelContext, now: Date = .now) {
        switch phase {
        case .focusing:
            tick(context: context, now: now)
            guard phase == .focusing else { return }
            secondsBeforePause = elapsed
            runningSince = nil
            timer?.invalidate()
            timer = nil
            phase = .paused
            activeSession?.breaksTaken += 1
            HabitNotificationService.shared.cancelFocusEnd()
            FocusActivityManager.shared.update(remainingSeconds: remaining, isRunning: false)
        case .paused:
            runningSince = now
            phase = .focusing
            HabitNotificationService.shared.scheduleFocusEnd(in: remaining, label: focusType.label)
            FocusActivityManager.shared.update(remainingSeconds: remaining, isRunning: true)
            startTimer(context: context)
        default:
            return
        }
        ChronicleAnimations.impact(.light)
    }

    // MARK: - Stop early
    func stop(context: ModelContext) {
        guard let session = finishSession(completed: false) else { return }
        // A session closed within seconds was a slip, not something to keep.
        if session.actualDuration < 10 { context.delete(session) }
        try? context.save()
        phase = .idle
        elapsed = 0
        loadHistory(context: context)
        ChronicleAnimations.impact(.light)
    }

    // MARK: - Complete
    private func complete(context: ModelContext) {
        guard let session = finishSession(completed: true) else { return }
        let duration = session.plannedDuration
        context.insert(TimelineEvent(
            sourceModuleID: "focus", sourceEntityID: session.id, eventType: .focusSession,
            title: "\(session.focusType.label) session completed", subtitle: "\(duration / 60) minutes"))
        try? context.save()

        phase = .completed
        ChronicleAnimations.notification(.success)
        loadHistory(context: context)

        // Shorter sessions still count, but only full ones earn XP.
        if duration >= 25 * 60, let profile = context.userProfile {
            let award: XPAward = duration >= 90 * 60 ? .focusSession90min
                               : duration >= 50 * 60 ? .focusSession50min
                               : .focusSession25min
            XPService.shared.award(award, to: profile, context: context)
            XPService.shared.checkFocusAchievements(totalHours: totalFocusHours, profile: profile, context: context)
        }
        DailyQuestService.shared.trackProgress(type: "focus_session", context: context)
        if duration >= 50 * 60 {
            DailyQuestService.shared.trackProgress(type: "long_focus", context: context)
        }
        XPService.shared.checkPerfectDay(context: context)
    }

    /// Back to the start screen after a finished session.
    func dismissCompleted() {
        phase = .idle
        elapsed = 0
        sessionTitle = ""
    }

    private func finishSession(completed: Bool) -> FocusSession? {
        guard let session = activeSession else { return nil }
        if !completed, let since = runningSince {
            elapsed = min(plannedDuration, secondsBeforePause + Int(Date.now.timeIntervalSince(since)))
        }
        timer?.invalidate()
        timer = nil
        session.actualDuration = elapsed
        session.wasCompleted   = completed
        session.endedAt        = .now
        activeSession = nil
        runningSince  = nil
        HabitNotificationService.shared.cancelFocusEnd()
        FocusActivityManager.shared.end()
        return session
    }

    // MARK: - Load history
    func loadHistory(context: ModelContext) {
        // Sessions the system cut short, because the app was closed, never got an end.
        let all = (try? context.fetch(
            FetchDescriptor<FocusSession>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)]))) ?? []
        let abandoned = all.filter { $0.endedAt == nil && $0.id != activeSession?.id }
        abandoned.forEach { context.delete($0) }
        if !abandoned.isEmpty { try? context.save() }
        sessions = all.filter { $0.endedAt != nil }
    }

    // MARK: - Stats
    var todayFocusMinutes: Int {
        completedSeconds(since: Date.now.startOfDay) / 60
    }

    var weekFocusHours: Double {
        Double(completedSeconds(since: Date.now.addingTimeInterval(-7 * 86_400))) / 3600
    }

    var totalFocusHours: Double { Double(completedSeconds(since: .distantPast)) / 3600 }

    var totalSessions: Int { sessions.filter(\.wasCompleted).count }

    private func completedSeconds(since start: Date) -> Int {
        sessions.filter { $0.startedAt >= start && $0.wasCompleted }.reduce(0) { $0 + $1.actualDuration }
    }
}
