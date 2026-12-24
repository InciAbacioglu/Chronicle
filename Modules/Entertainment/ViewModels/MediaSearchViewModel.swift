import SwiftUI
import Observation

@Observable
@MainActor
final class MediaSearchViewModel {

    var query       = ""
    var activeType  = MediaSearchType.movies
    var movieResults: [TMDBMovie]  = []
    var showResults:  [TMDBTVShow] = []
    var animeResults: [AniListMedia] = []
    var isSearching = false
    var hasSearched = false
    var errorMessage: String?
    var addedIDs:   Set<String> = []

    private var task: Task<Void, Never>? = nil

    enum MediaSearchType: String, CaseIterable, Identifiable {
        case movies = "Movies"
        case shows  = "TV Shows"
        case anime  = "Anime"
        var id: String { rawValue }
        var icon: String {
            switch self {
            case .movies: return "film"
            case .shows:  return "tv"
            case .anime:  return "sparkles.tv"
            }
        }
    }

    var results: Int {
        switch activeType {
        case .movies: return movieResults.count
        case .shows:  return showResults.count
        case .anime:  return animeResults.count
        }
    }

    func onQueryChange() {
        task?.cancel()
        guard !query.isBlank, query.count >= 2 else {
            clearResults(); return
        }
        task = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            await search()
        }
    }

    func search() async {
        guard !query.isBlank else { return }
        let asked = query, type = activeType
        isSearching = true
        errorMessage = nil
        do {
            switch type {
            case .movies:
                let found = TMDBService.shared.isConfigured
                    ? try await TMDBService.shared.searchMovies(query: asked)
                    : try await OpenMediaService.shared.searchMovies(query: asked)
                guard asked == query, type == activeType else { return }
                movieResults = found
            case .shows:
                let found = TMDBService.shared.isConfigured
                    ? try await TMDBService.shared.searchTV(query: asked)
                    : try await OpenMediaService.shared.searchShows(query: asked)
                guard asked == query, type == activeType else { return }
                showResults = found
            case .anime:
                let found = try await AniListService.shared.searchAnime(query: asked)
                guard asked == query, type == activeType else { return }
                animeResults = found
            }
            hasSearched = true
        } catch is CancellationError {
            return
        } catch {
            guard asked == query, type == activeType else { return }
            errorMessage = error.localizedDescription
        }
        isSearching = false
    }

    func clearResults() {
        movieResults = []; showResults = []; animeResults = []
        hasSearched  = false
        errorMessage = nil
        isSearching  = false
    }
}
