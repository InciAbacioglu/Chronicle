import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class BookDetailViewModel {

    var book: Book
    var sessions: [ReadingSession] = []
    var notes: [BookNote] = []
    var isLogging = false
    var showRatingSheet = false
    var showSessionSheet = false
    var showNoteSheet = false
    var pendingRating: Double = 0

    // Reading session inputs
    var sessionStartPage: String = ""
    var sessionEndPage: String = ""
    var sessionNotes: String = ""

    // Note inputs
    var noteContent: String = ""
    var noteType: NoteType = .note
    var notePage: String = ""

    init(book: Book) {
        self.book = book
        self.pendingRating = book.rating ?? 0
        self.sessions = book.sessions.sorted { $0.startedAt > $1.startedAt }
        self.notes    = book.notes.sorted    { $0.createdAt > $1.createdAt }
    }

    // MARK: - Session logging
    var isSessionValid: Bool {
        guard let s = Int(sessionStartPage), let e = Int(sessionEndPage) else { return false }
        return e > s
    }

    func logSession(context: ModelContext) throws {
        guard let start = Int(sessionStartPage), let end = Int(sessionEndPage), end > start else { return }

        let session      = ReadingSession(bookID: book.id, startPage: start, endPage: end)
        session.notes    = sessionNotes.isBlank ? nil : sessionNotes
        session.endedAt  = .now
        context.insert(session)

        // Update current page
        book.currentPage = max(book.currentPage, end)
        book.updatedAt   = .now

        // Auto-mark as reading if not already
        if book.readingStatus == .wantToRead { book.readingStatus = .reading }

        // Post timeline event
        let event = TimelineEvent(
            date: .now,
            sourceModuleID: "books",
            sourceEntityID: book.id,
            eventType: .readingSession,
            title: "Read \(end - start) pages of “\(book.title)”"
        )
        event.setMetadata(String(end - start), for: "pagesRead")
        context.insert(event)
        try context.save()

        sessions = book.sessions.sorted { $0.startedAt > $1.startedAt }
        sessionStartPage = String(end)
        sessionEndPage = ""
        sessionNotes = ""

        ChronicleAnimations.notification(.success)

        // XP + quest tracking
        if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
            XPService.shared.award(.readingSession, to: profile, context: context)
        }
        DailyQuestService.shared.trackProgress(type: "read_pages", by: end - start, context: context)
    }

    // MARK: - Note adding
    var isNoteValid: Bool { !noteContent.isBlank }

    func addNote(context: ModelContext) throws {
        let note  = BookNote(
            bookID:  book.id,
            content: noteContent,
            type:    noteType,
            page:    Int(notePage)
        )
        context.insert(note)
        try context.save()

        notes = book.notes.sorted { $0.createdAt > $1.createdAt }
        noteContent = ""
        notePage    = ""
        ChronicleAnimations.notification(.success)
    }

    // MARK: - Rating
    func submitRating(context: ModelContext) throws {
        book.rating    = pendingRating
        book.updatedAt = .now

        let event = TimelineEvent(
            sourceModuleID: "books",
            sourceEntityID: book.id,
            eventType: .bookRated,
            title: "Rated “\(book.title)”",
            subtitle: "\(String(format: "%.1f", pendingRating)) ★"
        )
        context.insert(event)
        try context.save()
        ChronicleAnimations.notification(.success)

        if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
            XPService.shared.award(.bookRated, to: profile, context: context)
        }
    }

    // MARK: - Stats
    var progressPercent: Int { Int(book.progressFraction * 100) }
    var remainingPages: Int? {
        guard let total = book.pageCount else { return nil }
        return max(0, total - book.currentPage)
    }
    var estimatedHoursLeft: Double? {
        guard let remaining = remainingPages, remaining > 0 else { return nil }
        let avgSpeed = averageReadingSpeed
        guard avgSpeed > 0 else { return nil }
        return Double(remaining) / avgSpeed / 60
    }
    var averageReadingSpeed: Double {
        let completed = sessions.filter { $0.duration != nil && $0.pagesRead > 0 }
        guard !completed.isEmpty else { return 0 }
        let totalPPM = completed.compactMap(\.readingSpeedPPM).reduce(0, +)
        return totalPPM / Double(completed.count)
    }
    var totalReadingTime: TimeInterval {
        sessions.compactMap(\.duration).reduce(0, +)
    }
}
