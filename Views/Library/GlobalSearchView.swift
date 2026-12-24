import SwiftUI
import SwiftData

/// Searches everything in the library. A result opens the module it belongs to.
struct GlobalSearchView: View {

    @Query(sort: \Book.updatedAt, order: .reverse)       private var books: [Book]
    @Query(sort: \MediaItem.updatedAt, order: .reverse)  private var media: [MediaItem]
    @Query(sort: \JournalEntry.date, order: .reverse)    private var journal: [JournalEntry]
    @Query(sort: \Habit.order)                           private var habits: [Habit]
    @Query(sort: \Goal.createdAt, order: .reverse)       private var goals: [Goal]
    @Query(sort: \BrainItem.updatedAt, order: .reverse)  private var notes: [BrainItem]

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private struct Hit: Identifiable {
        let id: UUID
        let title: String
        let detail: String
    }

    private var groups: [(segment: LibrarySegment, hits: [Hit])] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return [] }
        func matches(_ fields: String?...) -> Bool {
            fields.contains { $0?.localizedStandardContains(text) ?? false }
        }
        let all: [LibrarySegment: [Hit]] = [
            .books: books.filter { matches($0.title, $0.authorDisplay) || $0.notes.contains { $0.content.localizedStandardContains(text) } }
                .map { Hit(id: $0.id, title: $0.title, detail: $0.authorDisplay) },
            .entertainment: media.filter { matches($0.title) }
                .map { Hit(id: $0.id, title: $0.title, detail: $0.mediaType.label) },
            .journal: journal.filter { matches($0.title, $0.content, $0.locationName) }
                .map { Hit(id: $0.id, title: $0.title ?? $0.date.relativeLabel, detail: $0.preview) },
            .habits: habits.filter { matches($0.name, $0.category) }
                .map { Hit(id: $0.id, title: $0.name, detail: $0.category ?? $0.habitFrequency.label) },
            .goals: goals.filter { matches($0.title, $0.desc) || $0.milestones.contains { $0.title.localizedStandardContains(text) } }
                .map { Hit(id: $0.id, title: $0.title, detail: $0.category) },
            .brain: notes.filter { matches($0.title, $0.content, $0.tags.joined(separator: " ")) }
                .map { Hit(id: $0.id, title: $0.title, detail: $0.preview ?? $0.itemType.label) },
        ]
        return appState.enabledSegments.compactMap { segment in
            guard let hits = all[segment], !hits.isEmpty else { return nil }
            return (segment, hits)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(groups, id: \.segment) { group in
                    Section {
                        ForEach(group.hits.prefix(8)) { hit in
                            Button {
                                appState.openLibrary(group.segment)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(hit.title).foregroundStyle(.primary).lineLimit(1)
                                    if !hit.detail.isEmpty {
                                        Text(hit.detail).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                }
                            }
                        }
                    } header: {
                        Label("\(group.segment.label) (\(group.hits.count))", systemImage: group.segment.icon)
                    }
                }
            }
            .overlay {
                if query.isBlank {
                    ContentUnavailableView("Search everything", systemImage: "magnifyingglass",
                                           description: Text("Books, films, journal, habits, goals and notes."))
                } else if groups.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search everything")
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }
}
