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
        guard hasMore, !isSearching, !query.isBlank else { return }

        isSearching = true
        errorMessage = nil

        do {
            let newItems = try await service.search(query: query, maxResults: 20, startIndex: page * 20)
            if newItems.isEmpty { hasMore = false }
            results = reset ? newItems : results + newItems
            page += 1
            hasSearched = true
        } catch {
            errorMessage = (error as? APIError)?.localizedDescription ?? error.localizedDescription
        }

        isSearching = false
    }

    func loadMore() async {
        await performSearch(reset: false)
    }

    var isSearchByISBN: Bool {
        query.range(of: #"^\d{10,13}$"#, options: .regularExpression) != nil
    }
}
