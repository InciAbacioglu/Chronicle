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
        isSearching = true

        switch activeType {
        case .movies:
            movieResults = (try? await TMDBService.shared.searchMovies(query: query)) ?? []
        case .shows:
            showResults  = (try? await TMDBService.shared.searchTV(query: query)) ?? []
        case .anime:
            animeResults = (try? await AniListService.shared.searchAnime(query: query)) ?? []
        }

        hasSearched = true
        isSearching = false
    }

    func clearResults() {
        movieResults = []; showResults = []; animeResults = []
        hasSearched  = false
    }
}
