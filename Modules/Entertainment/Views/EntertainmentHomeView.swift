import SwiftUI
import SwiftData

struct EntertainmentHomeView: View {
    @State private var vm       = EntertainmentViewModel()
    @State private var showSearch = false
    @State private var selectedItem: MediaItem? = nil
    @Namespace private var namespace
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {
                    statsRow
                    if !vm.watchingNow.isEmpty { watchingNowSection }
                    // Trending lists need a TMDB key.
                    if TMDBService.shared.isConfigured { trendingSection }
                    myLibrarySection
                    Spacer(minLength: 90)
                }
                .padding(.top, ChronicleSpacing.m)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Entertainment")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSearch = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(ChronicleColors.entertainment)
                    }
                }
            }
            .onAppear {
                vm.load(context: context)
                Task { await vm.loadTrending() }
            }
            .sheet(isPresented: $showSearch, onDismiss: { vm.load(context: context) }) {
                MediaSearchView(onAdd: { item in
                    try? vm.save(item, context: context)
                })
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(ChronicleSpacing.largeRadius)
            }
            .navigationDestination(item: $selectedItem) { item in
                MediaDetailView(item: item, vm: vm)
            }
        }
    }

    // MARK: - Stats
    private var statsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: ChronicleSpacing.m) {
                statChip(icon: "film.fill",              value: "\(vm.items.filter { $0.mediaType == .movie }.count)", label: "Movies")
                statChip(icon: "tv.fill",                value: "\(vm.items.filter { $0.mediaType == .tvShow }.count)", label: "Shows")
                statChip(icon: "sparkles.tv",            value: "\(vm.items.filter { $0.mediaType == .anime }.count)", label: "Anime")
                statChip(icon: "clock.fill",             value: String(format: "%.0fh", vm.totalWatchHours),            label: "Watched")
                statChip(icon: "checkmark.circle.fill",  value: "\(vm.completedCount)",                                 label: "Finished")
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        }
    }

    private func statChip(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(ChronicleColors.entertainment)
            Text(value)
                .font(.system(size: 17, weight: .bold, design: .rounded).monospacedDigit())
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, ChronicleSpacing.l)
        .padding(.vertical, ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }

    // MARK: - Watching now
    private var watchingNowSection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Continue Watching").sectionHeader()
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ChronicleSpacing.m) {
                    ForEach(vm.watchingNow.prefix(8)) { item in
                        ContinueWatchingCard(item: item)
                            .onTapGesture { selectedItem = item }
                    }
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
        }
    }

    // MARK: - Trending
    @ViewBuilder
    private var trendingSection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            HStack {
                Text("Trending This Week").sectionHeader()
                Spacer()
                Text("TMDB").font(.system(size: 10, weight: .medium)).foregroundStyle(.quaternary)
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)

            if vm.isLoadingTrending {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ChronicleSpacing.m) {
                        ForEach(0..<6, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(uiColor: .systemGray5))
                                .frame(width: 110, height: 160)
                                .shimmer()
                        }
                    }
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ChronicleSpacing.m) {
                        ForEach(vm.trendingMovies.prefix(10)) { movie in
                            TrendingPosterCard(
                                title: movie.title,
                                posterURL: movie.posterURL?.absoluteString,
                                rating: movie.voteAverage.map { $0 / 2 }
                            ) {
                                let item = movie.toMediaItem()
                                try? vm.save(item, context: context)
                            }
                        }
                        ForEach(vm.trendingShows.prefix(5)) { show in
                            TrendingPosterCard(
                                title: show.name,
                                posterURL: show.posterURL?.absoluteString,
                                rating: show.voteAverage.map { $0 / 2 }
                            ) {
                                let item = show.toMediaItem()
                                try? vm.save(item, context: context)
                            }
                        }
                    }
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                }
            }
        }
    }

    // MARK: - My Library
    @ViewBuilder
    private var myLibrarySection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            HStack {
                Text("My Library").sectionHeader()
                Spacer()
                if !vm.items.isEmpty {
                    Text("\(vm.items.count) items")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.quaternary)
                }
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)

            if vm.items.isEmpty {
                EmptyStateView.entertainment { showSearch = true }
            } else {
                // Type filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ChronicleSpacing.s) {
                        typeFilterChip(nil, label: "All", icon: "square.grid.2x2")
                        ForEach(MediaType.allCases) { type in
                            typeFilterChip(type, label: type.label, icon: type.icon)
                        }
                    }
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                }

                LazyVStack(spacing: ChronicleSpacing.s) {
                    ForEach(vm.filtered.prefix(200)) { item in
                        MediaRowCard(item: item)
                            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                            .onTapGesture { selectedItem = item }
                            .slideIn()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func typeFilterChip(_ type: MediaType?, label: String, icon: String) -> some View {
        let selected = vm.typeFilter == type
        Button {
            ChronicleAnimations.selection()
            withAnimation(ChronicleAnimations.spring) { vm.typeFilter = type }
        } label: {
            Label(label, systemImage: icon)
                .font(.system(size: 13, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.white : Color.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(selected ? ChronicleColors.entertainment : Color(uiColor: .systemFill), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Continue Watching Card
private struct ContinueWatchingCard: View {
    let item: MediaItem

    var body: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.s) {
            AsyncImage(url: URL(string: item.posterURL ?? "")) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Color(ChronicleColors.entertainment.opacity(0.15))
                    .overlay(Image(systemName: item.mediaType.icon).foregroundStyle(ChronicleColors.entertainment))
            }
            .frame(width: 110, height: 155)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
            .overlay(alignment: .bottom) {
                if item.isSerial, let total = item.totalEpisodes, total > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Rectangle().fill(.black.opacity(0.5))
                            Rectangle()
                                .fill(ChronicleColors.entertainment)
                                .frame(width: geo.size.width * item.progressFraction)
                        }
                    }
                    .frame(height: 3)
                    .clipShape(RoundedRectangle(cornerRadius: 1.5))
                }
            }

            Text(item.title)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(2)
                .foregroundStyle(.primary)
                .frame(width: 110, alignment: .leading)
        }
    }
}

// MARK: - Trending Poster Card
private struct TrendingPosterCard: View {
    let title: String
    let posterURL: String?
    let rating: Double?
    let onAdd: () -> Void
    @State private var added = false

    var body: some View {
        ZStack(alignment: .bottom) {
            AsyncImage(url: URL(string: posterURL ?? "")) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Color(uiColor: .systemGray5)
                    .overlay(Image(systemName: "film").font(.title2).foregroundStyle(.secondary))
            }
            .frame(width: 110, height: 160)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 6, y: 3)

            // Add overlay
            LinearGradient(colors: [.clear, .black.opacity(0.75)],
                           startPoint: .center, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            HStack {
                if let r = rating {
                    Label(String(format: "%.1f", r), systemImage: "star.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.yellow)
                }
                Spacer()
                Button {
                    guard !added else { return }
                    ChronicleAnimations.impact()
                    withAnimation(ChronicleAnimations.springBouncy) { added = true }
                    onAdd()
                } label: {
                    Image(systemName: added ? "checkmark.circle.fill" : "plus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(added ? .green : .white)
                }
                .buttonStyle(.plain)
            }
            .padding(8)
        }
        .frame(width: 110, height: 160)
    }
}

// MARK: - Media Row Card
struct MediaRowCard: View {
    let item: MediaItem

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            AsyncImage(url: URL(string: item.posterURL ?? "")) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Color(ChronicleColors.entertainment.opacity(0.12))
                    .overlay(Image(systemName: item.mediaType.icon).foregroundStyle(ChronicleColors.entertainment))
            }
            .frame(width: 50, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)

                HStack(spacing: ChronicleSpacing.xs) {
                    ModuleChip(moduleID: "entertainment", icon: item.mediaType.icon, label: item.mediaType.label)
                    ModuleChip(moduleID: "entertainment", icon: item.watchStatus.icon, label: item.watchStatus.label)
                }

                if item.isSerial, let total = item.totalEpisodes {
                    Text("\(item.episodesWatched)/\(total) episodes")
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                if let rating = item.rating {
                    StarRating(rating: rating, size: 11)
                }
                if item.isSerial, item.totalEpisodes != nil {
                    ProgressRing(progress: item.progressFraction, lineWidth: 3,
                                 color: ChronicleColors.entertainment, size: 28)
                }
            }
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}
