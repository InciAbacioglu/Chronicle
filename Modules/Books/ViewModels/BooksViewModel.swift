import SwiftUI
import SwiftData
import Observation

@Observable
@MainActor
final class BooksViewModel {

    // MARK: - State
    var books: [Book] = []
    var statusFilter: ReadingStatus? = nil
    var isLoading = false
    var errorMessage: String? = nil

    // MARK: - Stats (computed live)
    var readCount:        Int    { books.filter { $0.readingStatus == .read }.count }
    var readingCount:     Int    { books.filter { $0.readingStatus == .reading }.count }
    var wantToReadCount:  Int    { books.filter { $0.readingStatus == .wantToRead }.count }
    var totalPagesRead:   Int    { books.reduce(0) { $0 + $1.totalPagesRead } }
    var averageRating:    Double { let rated = books.compactMap(\.rating); return rated.isEmpty ? 0 : rated.reduce(0,+) / Double(rated.count) }

    var currentlyReading: [Book] { books.filter { $0.readingStatus == .reading } }
    var recentlyFinished: [Book] { books.filter { $0.readingStatus == .read }.prefix(5).map { $0 } }

    var filtered: [Book] {
        guard let s = statusFilter else { return books }
        return books.filter { $0.readingStatus == s }
    }

    // MARK: - Dependencies
    private let googleBooks = GoogleBooksService.shared

    // MARK: - Load
    func load(context: ModelContext) {
        do {
            books = try context.fetch(
                FetchDescriptor<Book>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Save book
    func save(_ book: Book, context: ModelContext) throws {
        context.insert(book)
        let event = TimelineEvent(
            sourceModuleID: "books",
            sourceEntityID: book.id,
            eventType: .bookStarted,
            title: "Added “\(book.title)”",
            subtitle: book.authorDisplay
        )
        context.insert(event)
        try context.save()
        load(context: context)
        awardXP(.bookAdded, context: context)
        checkAchievements(context: context)
        ChronicleAnimations.notification(.success)
    }

    // MARK: - Update status
    func updateStatus(_ book: Book, to status: ReadingStatus, context: ModelContext) throws {
        guard book.readingStatus != status else { return }
        book.readingStatus = status
        if status == .reading && book.startedAt == nil { book.startedAt = .now }

        // Finishing the same book twice doesn't pay twice.
        let firstFinish = status == .read && !context.hasTimelineEvent(.bookFinished, for: book.id)
        if status == .read {
            book.finishedAt = .now
            if let pages = book.pageCount { book.currentPage = pages }
            if firstFinish {
                context.insert(TimelineEvent(
                    sourceModuleID: "books", sourceEntityID: book.id, eventType: .bookFinished,
                    title: "Finished “\(book.title)”", subtitle: book.authorDisplay))
            }
            ChronicleAnimations.notification(.success)
        } else {
            book.finishedAt = nil
        }

        try context.save()
        load(context: context)
        if firstFinish { awardXP(.bookFinished, context: context) }
        checkAchievements(context: context)
    }

    private func checkAchievements(context: ModelContext) {
        guard let profile = context.userProfile else { return }
        XPService.shared.checkBooksAchievements(
            totalCount: books.count, readCount: readCount, profile: profile, context: context)
    }

    // MARK: - Delete
    func delete(_ book: Book, context: ModelContext) throws {
        context.deleteTimelineEvents(for: book.id)
        context.delete(book)
        try context.save()
        load(context: context)
    }

    // MARK: - XP helpers
    private func awardXP(_ award: XPAward, context: ModelContext) {
        if let profile = context.userProfile {
            XPService.shared.award(award, to: profile, context: context)
        }
    }
}
