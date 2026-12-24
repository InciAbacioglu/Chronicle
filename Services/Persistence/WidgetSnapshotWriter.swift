import Foundation
import SwiftData
import WidgetKit

@MainActor
enum WidgetSnapshotWriter {

    static func make(context: ModelContext, now: Date = .now) -> WidgetSnapshot {
        var snapshot = WidgetSnapshot()

        let habits = ((try? context.fetch(FetchDescriptor<Habit>())) ?? []).filter { !$0.isArchived }
        if let top = habits.max(by: { ($0.streak, $0.totalCompletions) < ($1.streak, $1.totalCompletions) }) {
            snapshot.habit = .init(name: top.name, streak: top.streak,
                                   lastCompleted: top.completions.map(\.completedAt).max(),
                                   colorHex: top.colorHex)
        }

        let books = (try? context.fetch(FetchDescriptor<Book>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))) ?? []
        if let book = books.first(where: \.isCurrentlyReading) {
            snapshot.book = .init(title: book.title, author: book.authorDisplay,
                                  currentPage: book.currentPage, totalPages: book.pageCount)
        }

        let today = now.startOfDay
        snapshot.focusDates = ((try? context.fetch(FetchDescriptor<FocusSession>())) ?? [])
            .filter { $0.wasCompleted && $0.startedAt >= today }
            .map(\.startedAt)

        // Private entries never leave the app.
        var recent = FetchDescriptor<TimelineEvent>(
            predicate: #Predicate { $0.date >= today && !$0.isPrivate },
            sortBy: [SortDescriptor(\.date, order: .reverse)])
        recent.fetchLimit = 8
        snapshot.events = ((try? context.fetch(recent)) ?? []).map {
            .init(date: $0.date, icon: $0.type?.icon ?? "circle.fill",
                  title: $0.title, moduleID: $0.sourceModuleID)
        }
        return snapshot
    }

    static func write(context: ModelContext) {
        let snapshot = make(context: context)
        guard snapshot != WidgetSnapshot.load() else { return }
        snapshot.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
