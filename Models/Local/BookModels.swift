import Foundation
import SwiftData

@Model
final class Book {
    @Attribute(.unique) var id: UUID
    var googleBooksID: String?
    var openLibraryID: String?
    var isbn: String?
    var title: String
    var authors: [String]
    @Attribute(.externalStorage) var coverData: Data?
    var coverURL: String?
    var genres: [String]
    var pageCount: Int?
    var publishedDate: String?
    var desc: String?
    var status: String                    // ReadingStatus.rawValue
    var startedAt: Date?
    var finishedAt: Date?
    var currentPage: Int
    var rating: Double?                   // 0.0–5.0, 0.5 increments
    var review: String?
    var isFavorite: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade) var sessions:  [ReadingSession]
    @Relationship(deleteRule: .cascade) var notes:     [BookNote]

    init(
        title: String,
        authors: [String] = [],
        coverURL: String? = nil,
        pageCount: Int? = nil,
        desc: String? = nil,
        status: ReadingStatus = .wantToRead
    ) {
        self.id          = UUID()
        self.title       = title
        self.authors     = authors
        self.coverURL    = coverURL
        self.genres      = []
        self.pageCount   = pageCount
        self.desc        = desc
        self.status      = status.rawValue
        self.currentPage = 0
        self.isFavorite  = false
        self.createdAt   = .now
        self.updatedAt   = .now
        self.sessions    = []
        self.notes       = []
    }

    var readingStatus: ReadingStatus {
        get { ReadingStatus(rawValue: status) ?? .wantToRead }
        set { status = newValue.rawValue; updatedAt = .now }
    }

    var progressFraction: Double {
        guard let total = pageCount, total > 0 else { return 0 }
        return Double(currentPage) / Double(total)
    }

    var totalPagesRead: Int {
        sessions.reduce(0) { $0 + $1.pagesRead }
    }

    var authorDisplay: String {
        authors.joined(separator: ", ")
    }

    var isCurrentlyReading: Bool { readingStatus == .reading }
}

@Model
final class ReadingSession {
    @Attribute(.unique) var id: UUID
    var bookID: UUID
    var startedAt: Date
    var endedAt: Date?
    var startPage: Int
    var endPage: Int
    var notes: String?
    var location: String?

    init(bookID: UUID, startPage: Int, endPage: Int) {
        self.id        = UUID()
        self.bookID    = bookID
        self.startedAt = .now
        self.startPage = startPage
        self.endPage   = endPage
    }

    var pagesRead: Int { max(0, endPage - startPage) }

    var duration: TimeInterval? {
        guard let end = endedAt else { return nil }
        return end.timeIntervalSince(startedAt)
    }

    var readingSpeedPPM: Double? {
        guard let dur = duration, dur > 0 else { return nil }
        return Double(pagesRead) / (dur / 60)
    }
}

@Model
final class BookNote {
    @Attribute(.unique) var id: UUID
    var bookID: UUID
    var page: Int?
    var chapter: String?
    var content: String
    var type: String                      // NoteType.rawValue
    var createdAt: Date

    init(bookID: UUID, content: String, type: NoteType = .note, page: Int? = nil) {
        self.id        = UUID()
        self.bookID    = bookID
        self.content   = content
        self.type      = type.rawValue
        self.page      = page
        self.createdAt = .now
    }

    var noteType: NoteType {
        NoteType(rawValue: type) ?? .note
    }
}
