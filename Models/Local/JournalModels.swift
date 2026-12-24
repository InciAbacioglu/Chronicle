import Foundation
import SwiftData

@Model
final class JournalEntry {
    @Attribute(.unique) var id: UUID
    var date: Date
    var title: String?
    var content: String
    var mood: String?                     // MoodType.rawValue
    var moodIntensity: Double?            // 0.0–1.0
    var weather: String?
    var locationName: String?
    var latitude: Double?
    var longitude: Double?
    var wordCount: Int
    var isFavorite: Bool
    var isPrivate: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade) var attachments: [JournalAttachment]

    init(date: Date = .now, content: String = "") {
        self.id         = UUID()
        self.date       = date
        self.content    = content
        self.wordCount  = content.wordCount
        self.isFavorite = false
        self.isPrivate  = false
        self.createdAt  = .now
        self.updatedAt  = .now
        self.attachments = []
    }

    var moodType: MoodType? {
        get { mood.flatMap { MoodType(rawValue: $0) } }
        set { mood = newValue?.rawValue }
    }

    var preview: String {
        content.truncated(to: 120)
    }

    var hasLocation: Bool {
        latitude != nil && longitude != nil
    }
}

@Model
final class JournalAttachment {
    @Attribute(.unique) var id: UUID
    var entryID: UUID
    var type: String                       // AttachmentType.rawValue
    @Attribute(.externalStorage) var data: Data
    @Attribute(.externalStorage) var thumbnail: Data?
    var filename: String
    var createdAt: Date

    init(entryID: UUID, type: AttachmentType, data: Data, filename: String) {
        self.id        = UUID()
        self.entryID   = entryID
        self.type      = type.rawValue
        self.data      = data
        self.filename  = filename
        self.createdAt = .now
    }

    var attachmentType: AttachmentType {
        AttachmentType(rawValue: type) ?? .photo
    }
}
