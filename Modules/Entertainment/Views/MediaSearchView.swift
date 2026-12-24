import SwiftUI

struct MediaSearchView: View {
    let onAdd: (MediaItem) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var vm = MediaSearchViewModel()
    @State private var showManual = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Type selector
                typePicker
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                    .padding(.vertical, ChronicleSpacing.m)

                // Search bar
                searchBar
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                    .padding(.bottom, ChronicleSpacing.m)

                Divider()

                // Results
                resultsContent
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Add Media")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Add by hand") { showManual = true }
                }
            }
            .sheet(isPresented: $showManual) {
                ManualMediaSheet(title: vm.query, type: vm.activeType) { item in
                    onAdd(item)
                    dismiss()
                }
            }
        }
    }

    // MARK: - Type picker
    private var typePicker: some View {
        HStack(spacing: ChronicleSpacing.s) {
            ForEach(MediaSearchViewModel.MediaSearchType.allCases) { type in
                typeChip(type)
            }
            Spacer()
        }
    }

    @ViewBuilder
    private func typeChip(_ type: MediaSearchViewModel.MediaSearchType) -> some View {
        let selected = vm.activeType == type
        Button {
            ChronicleAnimations.selection()
            withAnimation(ChronicleAnimations.spring) {
                vm.activeType = type
                vm.clearResults()
                if !vm.query.isBlank { Task { await vm.search() } }
            }
        } label: {
            Label(type.rawValue, systemImage: type.icon)
                .font(.system(size: 13, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.white : Color.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    selected ? ChronicleColors.entertainment : Color(uiColor: .systemFill),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Search bar
    private var searchBar: some View {
        HStack(spacing: ChronicleSpacing.s) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .font(.system(size: 16, weight: .medium))

            TextField(placeholderText, text: $vm.query)
                .font(.system(size: 16))
                .autocorrectionDisabled()
                .onChange(of: vm.query) { _, _ in vm.onQueryChange() }

            if !vm.query.isEmpty {
                Button {
                    vm.query = ""
                    vm.clearResults()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }

            if vm.isSearching {
                ProgressView()
                    .scaleEffect(0.8)
            }
        }
        .padding(.horizontal, ChronicleSpacing.m)
        .padding(.vertical, 12)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var placeholderText: String {
        switch vm.activeType {
        case .movies: return "Search movies…"
        case .shows:  return "Search TV shows…"
        case .anime:  return "Search anime…"
        }
    }

    // MARK: - Results
    @ViewBuilder
    private var resultsContent: some View {
        if let message = vm.errorMessage {
            ContentUnavailableView {
                Label("Search didn't work", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Add by hand") { showManual = true }
            }
        } else if !vm.hasSearched && vm.query.isBlank {
            emptyPrompt
        } else if vm.hasSearched && vm.results == 0 && !vm.isSearching {
            noResults
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    switch vm.activeType {
                    case .movies:
                        ForEach(vm.movieResults) { movie in
                            MovieResultRow(
                                movie: movie,
                                isAdded: vm.addedIDs.contains(movie.id.description)
                            ) {
                                let item = movie.toMediaItem()
                                vm.addedIDs.insert(movie.id.description)
                                onAdd(item)
                                ChronicleAnimations.notification(.success)
                            }
                            Divider().padding(.leading, 76)
                        }

                    case .shows:
                        ForEach(vm.showResults) { show in
                            TVResultRow(
                                show: show,
                                isAdded: vm.addedIDs.contains(show.id.description)
                            ) {
                                let item = show.toMediaItem()
                                vm.addedIDs.insert(show.id.description)
                                onAdd(item)
                                ChronicleAnimations.notification(.success)
                            }
                            Divider().padding(.leading, 76)
                        }

                    case .anime:
                        ForEach(vm.animeResults) { anime in
                            AnimeResultRow(
                                anime: anime,
                                isAdded: vm.addedIDs.contains("\(anime.id)")
                            ) {
                                let item = anime.toMediaItem()
                                vm.addedIDs.insert("\(anime.id)")
                                onAdd(item)
                                ChronicleAnimations.notification(.success)
                            }
                            Divider().padding(.leading, 76)
                        }
                    }
                }
                .padding(.bottom, 40)
            }
        }
    }

    private var emptyPrompt: some View {
        VStack(spacing: ChronicleSpacing.l) {
            Spacer()
            Image(systemName: "popcorn.fill")
                .font(.system(size: 52))
                .foregroundStyle(ChronicleColors.entertainment.opacity(0.4))
                .symbolEffect(.bounce, options: .repeat(3).speed(0.5))
            Text("Search for movies, shows, or anime\nto add to your library.")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
    }

    private var noResults: some View {
        VStack(spacing: ChronicleSpacing.l) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(.quaternary)
            Text("No results for “\(vm.query)”")
                .font(.system(size: 16, weight: .medium))
            Text("Try a different title or spelling.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
            Button("Add by hand") { showManual = true }
                .foregroundStyle(ChronicleColors.entertainment)
            Spacer()
        }
    }
}

// MARK: - Adding a title by hand
private struct ManualMediaSheet: View {
    @State var title: String
    @State private var type: MediaType
    @State private var episodes = ""
    let onSave: (MediaItem) -> Void
    @Environment(\.dismiss) private var dismiss

    init(title: String, type: MediaSearchViewModel.MediaSearchType, onSave: @escaping (MediaItem) -> Void) {
        _title = State(initialValue: title)
        _type = State(initialValue: type == .movies ? .movie : type == .shows ? .tvShow : .anime)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                Picker("Type", selection: $type) {
                    ForEach(MediaType.allCases) { Text($0.label).tag($0) }
                }
                if type == .tvShow || type == .anime {
                    TextField("Episodes (optional)", text: $episodes).keyboardType(.numberPad)
                }
            }
            .navigationTitle("New Title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let item = MediaItem(title: title.trimmingCharacters(in: .whitespaces), type: type)
                        if item.isSerial { item.totalEpisodes = Int(episodes).flatMap { $0 > 0 ? $0 : nil } }
                        onSave(item)
                        dismiss()
                    }
                    .disabled(title.isBlank)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Movie Result Row
private struct MovieResultRow: View {
    let movie: TMDBMovie
    let isAdded: Bool
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            PosterThumbnail(url: movie.posterURL?.absoluteString, icon: "film")

            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(2)

                HStack(spacing: ChronicleSpacing.xs) {
                    if let date = movie.releaseDate, date.count >= 4 {
                        Text(String(date.prefix(4)))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    if let vote = movie.voteAverage, vote > 0 {
                        Label(String(format: "%.1f", vote / 2), systemImage: "star.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.yellow)
                    }
                }

                if let overview = movie.overview, !overview.isEmpty {
                    Text(overview)
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                }
            }

            Spacer()

            AddMediaButton(isAdded: isAdded, onAdd: onAdd)
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        .padding(.vertical, ChronicleSpacing.m)
        .contentShape(Rectangle())
    }
}

// MARK: - TV Result Row
private struct TVResultRow: View {
    let show: TMDBTVShow
    let isAdded: Bool
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            PosterThumbnail(url: show.posterURL?.absoluteString, icon: "tv")

            VStack(alignment: .leading, spacing: 4) {
                Text(show.name)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(2)

                HStack(spacing: ChronicleSpacing.xs) {
                    if let date = show.firstAirDate, date.count >= 4 {
                        Text(String(date.prefix(4)))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    if let vote = show.voteAverage, vote > 0 {
                        Label(String(format: "%.1f", vote / 2), systemImage: "star.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.yellow)
                    }
                }

                if let overview = show.overview, !overview.isEmpty {
                    Text(overview)
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                }
            }

            Spacer()

            AddMediaButton(isAdded: isAdded, onAdd: onAdd)
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        .padding(.vertical, ChronicleSpacing.m)
        .contentShape(Rectangle())
    }
}

// MARK: - Anime Result Row
private struct AnimeResultRow: View {
    let anime: AniListMedia
    let isAdded: Bool
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            PosterThumbnail(url: anime.coverImage?.large, icon: "sparkles.tv")

            VStack(alignment: .leading, spacing: 4) {
                Text(anime.title.english ?? anime.title.romaji ?? "Unknown")
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(2)

                HStack(spacing: ChronicleSpacing.xs) {
                    if let year = anime.startDate?.year {
                        Text(String(year))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    if let eps = anime.episodes {
                        Text("\(eps) eps")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    if let score = anime.averageScore {
                        Label(String(format: "%.1f", Double(score) / 20.0), systemImage: "star.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.yellow)
                    }
                }

                if let desc = anime.description, !desc.isEmpty {
                    Text(desc.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression))
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                }
            }

            Spacer()

            AddMediaButton(isAdded: isAdded, onAdd: onAdd)
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        .padding(.vertical, ChronicleSpacing.m)
        .contentShape(Rectangle())
    }
}

// MARK: - Shared sub-components

private struct PosterThumbnail: View {
    let url: String?
    let icon: String

    var body: some View {
        AsyncImage(url: URL(string: url ?? "")) { img in
            img.resizable().scaledToFill()
        } placeholder: {
            Color(ChronicleColors.entertainment.opacity(0.12))
                .overlay(
                    Image(systemName: icon)
                        .foregroundStyle(ChronicleColors.entertainment)
                )
        }
        .frame(width: 52, height: 76)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct AddMediaButton: View {
    let isAdded: Bool
    let onAdd: () -> Void

    var body: some View {
        Button {
            guard !isAdded else { return }
            ChronicleAnimations.impact()
            onAdd()
        } label: {
            ZStack {
                Circle()
                    .fill(isAdded ? Color.green.opacity(0.12) : ChronicleColors.entertainment.opacity(0.1))
                    .frame(width: 36, height: 36)
                Image(systemName: isAdded ? "checkmark" : "plus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isAdded ? .green : ChronicleColors.entertainment)
            }
        }
        .buttonStyle(.plain)
        .animation(ChronicleAnimations.springBouncy, value: isAdded)
    }
}
