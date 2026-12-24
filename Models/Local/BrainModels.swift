import Foundation
import SwiftData

@Model
final class BrainItem {
    @Attribute(.unique) var id: UUID
    var type: String                       // BrainItemType.rawValue
    var title: String
    var content: String?
    var url: String?
    var tags: [String]
    var isPinned: Bool
    var isFavorite: Bool
    var archivedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    init(
        type: BrainItemType = .note,
        title: String,
        content: String? = nil,
        url: String? = nil,
        tags: [String] = []
    ) {
        self.id         = UUID()
        self.type       = type.rawValue
        self.title      = title
        self.content    = content
        self.url        = url
        self.tags       = tags
        self.isPinned   = false
        self.isFavorite = false
        self.createdAt  = .now
        self.updatedAt  = .now
    }

    var itemType: BrainItemType {
        BrainItemType(rawValue: type) ?? .note
    }

    var isArchived: Bool { archivedAt != nil }

    var preview: String? {
        content?.truncated(to: 80)
    }
}
