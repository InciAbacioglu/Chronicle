import Foundation
import SwiftData

@Model
final class TimelineEvent {
    @Attribute(.unique) var id: UUID
    var date: Date
    var sourceModuleID: String
    var sourceEntityID: UUID
    var eventType: String              // TimelineEventType.rawValue
    var title: String
    var subtitle: String?
    @Attribute(.externalStorage) var thumbnailData: Data?
    var isPrivate: Bool
    var createdAt: Date

    // Flexible metadata stored as parallel arrays (SwiftData doesn't support [String:String])
    var metadataKeys:   [String]
    var metadataValues: [String]

    init(
        date: Date = .now,
        sourceModuleID: String,
        sourceEntityID: UUID,
        eventType: TimelineEventType,
        title: String,
        subtitle: String? = nil,
        isPrivate: Bool = false
    ) {
        self.id             = UUID()
        self.date           = date
        self.sourceModuleID = sourceModuleID
        self.sourceEntityID = sourceEntityID
        self.eventType      = eventType.rawValue
        self.title          = title
        self.subtitle       = subtitle
        self.isPrivate      = isPrivate
        self.createdAt      = .now
        self.metadataKeys   = []
        self.metadataValues = []
    }

    var type: TimelineEventType? {
        TimelineEventType(rawValue: eventType)
    }

    var metadata: [String: String] {
        get {
            Dictionary(uniqueKeysWithValues: zip(metadataKeys, metadataValues))
        }
        set {
            metadataKeys   = Array(newValue.keys)
            metadataValues = Array(newValue.values)
        }
    }

    func setMetadata(_ value: String, for key: String) {
        if let index = metadataKeys.firstIndex(of: key) {
            metadataValues[index] = value
        } else {
            metadataKeys.append(key)
            metadataValues.append(value)
        }
    }
}
