import CoreHaptics
import UIKit

// MARK: - Chronicle Haptics Engine
/// Custom CoreHaptics patterns for premium gamification moments.
/// Falls back silently on devices without Taptic Engine.
@MainActor
final class ChronicleHapticsEngine {

    static let shared = ChronicleHapticsEngine()
    private init() { prepare() }

    private var engine: CHHapticEngine?

    // MARK: - Setup
    private func prepare() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            engine = try CHHapticEngine()
            engine?.resetHandler = { [weak self] in
                try? self?.engine?.start()
            }
            engine?.stoppedHandler = { _ in }
            try engine?.start()
        } catch {
            print("⚡️ Haptics engine failed:", error)
        }
    }

    // MARK: - Level Up 🎉
    /// Ascending 5-pulse pattern — feels like "rising" through a level.
    func playLevelUp() {
        guard let engine else { fallbackLevelUp(); return }

        var events: [CHHapticEvent] = []
        let intensities: [Float] = [0.3, 0.5, 0.65, 0.8, 1.0]
        let sharpnesses: [Float] = [0.5, 0.6, 0.7, 0.8, 1.0]

        for (i, (intensity, sharpness)) in zip(intensities, sharpnesses).enumerated() {
            let time = Double(i) * 0.12
            events.append(CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
                ],
                relativeTime: time
            ))
        }

        // Final sustained rumble
        events.append(CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3),
            ],
            relativeTime: 0.6,
            duration: 0.25
        ))

        play(events: events, engine: engine)
    }

    // MARK: - Achievement Unlocked 🏆
    /// Sharp double-tap then soft sustain — clear and celebratory.
    func playAchievementUnlocked() {
        guard let engine else { fallbackAchievement(); return }

        let events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8),
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6),
                ],
                relativeTime: 0.15
            ),
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2),
                ],
                relativeTime: 0.3,
                duration: 0.35
            ),
        ]

        play(events: events, engine: engine)
    }

    // MARK: - Quest Complete ✅
    /// Single sharp tap — quick, satisfying, not overwhelming.
    func playQuestComplete() {
        guard let engine else {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            return
        }

        let events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.9),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9),
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4),
                ],
                relativeTime: 0.1
            ),
        ]

        play(events: events, engine: engine)
    }

    // MARK: - Habit Streak Milestone 🔥
    /// Three rising pulses — rewards momentum.
    func playStreakMilestone() {
        guard let engine else {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            return
        }

        let events: [CHHapticEvent] = (0..<3).map { i in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5 + Float(i) * 0.25),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6),
                ],
                relativeTime: Double(i) * 0.18
            )
        }

        play(events: events, engine: engine)
    }

    // MARK: - Private helpers
    private func play(events: [CHHapticEvent], engine: CHHapticEngine) {
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player  = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("⚡️ Haptic play error:", error)
        }
    }

    private func fallbackLevelUp() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            gen.notificationOccurred(.success)
        }
    }

    private func fallbackAchievement() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
