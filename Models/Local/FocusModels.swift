import Foundation
import SwiftData

@Model
final class FocusSession {
    @Attribute(.unique) var id: UUID
    var sessionTitle: String?
    var type: String                       // FocusType.rawValue
    var plannedDuration: Int               // seconds
    var actualDuration: Int                // seconds
    var startedAt: Date
    var endedAt: Date?
    var wasCompleted: Bool
    var breaksTaken: Int
    var notes: String?
    var tags: [String]

    init(
        type: FocusType = .pomodoro,
        plannedDuration: Int? = nil,
        title: String? = nil
    ) {
        self.id              = UUID()
        self.type            = type.rawValue
        self.plannedDuration = plannedDuration ?? type.defaultDuration
        self.actualDuration  = 0
        self.startedAt       = .now
        self.wasCompleted    = false
        self.breaksTaken     = 0
        self.tags            = []
        self.sessionTitle    = title
    }

    var focusType: FocusType {
        FocusType(rawValue: type) ?? .pomodoro
    }

    var completionFraction: Double {
        guard plannedDuration > 0 else { return 0 }
        return Double(actualDuration) / Double(plannedDuration)
    }

    var durationFormatted: String {
        let mins = actualDuration / 60
        let secs = actualDuration % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
