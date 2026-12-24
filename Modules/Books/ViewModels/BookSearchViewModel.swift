import SwiftUI
import Observation

@Observable
@MainActor
final class BookSearchViewModel {

    // MARK: - State
    var query: String = ""
    var results: [GoogleBookItem] = []
    var isSearching = false
    var errorMessage: String? = nil
    var hasSearched = false
    var page = 0
    var hasMore = true

    private var searchTask: Task<Void, Never>? = nil
    private let service = GoogleBooksService.shared

    // MARK: - Debounced search
    func onQueryChange() {
        searchTask?.cancel()
        guard !query.isBlank, query.count >= 2 else {
            results = []
            hasSearched = false
            return
        }

        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            await performSearch(reset: true)
        }
    }

    func performSearch(reset: Bool) async {
        if reset { page = 0; results = []; hasMore = true }
        // A new query takes over from the one still running; only paging has to wait.
        guard hasMore, reset || !isSearching, !query.isBlank else { return }
        let asked = query

        isSearching = true
        errorMessage = nil

        do {
            let newItems = try await findBooks(asked, startIndex: page * 20)
            guard asked == query else { return }
            if newItems.isEmpty { hasMore = false }
            let known = Set(results.map(\.id))
            results += newItems.filter { !known.contains($0.id) }
            page += 1
            hasSearched = true
        } catch is CancellationError {
            return
        } catch {
            guard asked == query else { return }
            errorMessage = (error as? APIError)?.localizedDescription ?? error.localizedDescription
        }

        isSearching = false
    }

    private func findBooks(_ text: String, startIndex: Int) async throws -> [GoogleBookItem] {
        if service.isConfigured,
           let found = try? await service.search(query: text, startIndex: startIndex), !found.isEmpty {
            return found
        }
        return try await OpenLibraryService.shared.search(query: text, offset: startIndex)
    }

    func loadMore() async {
        await performSearch(reset: false)
    }
}
