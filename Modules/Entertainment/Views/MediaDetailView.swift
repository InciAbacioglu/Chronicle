import SwiftUI
import SwiftData

struct MediaDetailView: View {
    let item: MediaItem
    @Bindable var vm: EntertainmentViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var showLogSheet   = false
    @State private var showEditRating = false
    @State private var showDeleteAlert = false
    @State private var tmdbDetail: TMDBMovieDetail? = nil
    @State private var isLoadingDetail = false

    private var accentColor: Color { ChronicleColors.entertainment }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                heroSection
                    .ignoresSafeArea(edges: .top)

                VStack(spacing: ChronicleSpacing.xl2) {
                    quickActions
                        .padding(.top, ChronicleSpacing.l)

                    if let overview = item.overview, !overview.isEmpty {
                        overviewSection(overview)
                    }

                    if item.isSerial {
                        episodeProgressSection
                    }

                    statsSection

                    if let detail = tmdbDetail, let cast = detail.credits?.cast, !cast.isEmpty {
                        castSection(cast)
                    }

                    ratingSection

                    if !item.watchSessions.isEmpty {
                        watchHistorySection
                    }

                    dangerZone

                    Spacer(minLength: 100)
                }
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        try? vm.toggleFavorite(item, context: context)
                    } label: {
                        Label(
                            item.isFavorite ? "Remove from Favorites" : "Add to Favorites",
                            systemImage: item.isFavorite ? "heart.slash" : "heart"
                        )
                    }
                    Divider()
                    Button(role: .destructive) { showDeleteAlert = true } label: {
                        Label("Remove from Library", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showLogSheet) {
            LogWatchSheet(item: item, vm: vm)
                .presentationDetents(item.isSerial ? [.medium] : [.fraction(0.45)])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(ChronicleSpacing.largeRadius)
        }
        .alert("Remove from Library?", isPresented: $showDeleteAlert) {
            Button("Remove", role: .destructive) {
                try? vm.delete(item, context: context)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("“\(item.title)” and all its watch history will be permanently deleted.")
        }
        .task {
            if let tmdbID = item.tmdbID, item.mediaType == .movie {
                isLoadingDetail = true
                tmdbDetail = try? await TMDBService.shared.movieDetail(id: tmdbID)
                isLoadingDetail = false
            }
        }
    }

    // MARK: - Hero
    private var heroSection: some View {
        ZStack(alignment: .bottom) {
            // Backdrop
            AsyncImage(url: URL(string: item.posterURL ?? "")) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                LinearGradient(
                    colors: [accentColor.opacity(0.6), accentColor.opacity(0.2)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
            }
            .frame(maxWidth: .infinity)
            .frame(height: 340)
            .clipped()

            // Gradient fade
            LinearGradient(
                colors: [.clear, Color(uiColor: .systemGroupedBackground)],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: 200)

            // Info overlay
            HStack(alignment: .bottom, spacing: ChronicleSpacing.m) {
                // Small poster
                AsyncImage(url: URL(string: item.posterURL ?? "")) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    Color(accentColor.opacity(0.2))
                        .overlay(Image(systemName: item.mediaType.icon).foregroundStyle(accentColor))
                }
                .frame(width: 90, height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .shadow(color: .black.opacity(0.4), radius: 12, y: 6)

                VStack(alignment: .leading, spacing: ChronicleSpacing.xs) {
                    Text(item.title)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .lineLimit(3)
                        .shadow(radius: 2)

                    HStack(spacing: ChronicleSpacing.s) {
                        ModuleChip(moduleID: "entertainment",
                                   icon: item.mediaType.icon,
                                   label: item.mediaType.label)

                        if let year = item.releaseDate, year.count >= 4 {
                            Text(String(year.prefix(4)))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.secondary)
                        }

                        if item.isFavorite {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(.pink)
                        }
                    }
                }

                Spacer()
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
            .padding(.bottom, ChronicleSpacing.m)
        }
        .frame(height: 340)
    }

    // MARK: - Quick actions
    private var quickActions: some View {
        HStack(spacing: ChronicleSpacing.m) {
            // Status picker
            Menu {
                ForEach(WatchStatus.allCases) { status in
                    Button {
                        ChronicleAnimations.impact()
                        try? vm.updateStatus(item, to: status, context: context)
                    } label: {
                        Label(status.label, systemImage: status.icon)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: item.watchStatus.icon)
                    Text(item.watchStatus.label)
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, ChronicleSpacing.m)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(accentColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)

            // Log button
            Button {
                showLogSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle")
                    Text(item.isSerial ? "Log Episode" : "Log Watch")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(accentColor)
                .padding(.horizontal, ChronicleSpacing.m)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(accentColor.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Overview
    private func overviewSection(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Overview").sectionHeader()
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Episode Progress
    private var episodeProgressSection: some View {
        ChronicleCard(moduleColor: accentColor) {
            VStack(spacing: ChronicleSpacing.m) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Episode Progress")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.secondary)
                        if let total = item.totalEpisodes {
                            Text("\(item.episodesWatched) / \(total)")
                                .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                        } else {
                            Text("\(item.episodesWatched) watched")
                                .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                        }
                    }

                    Spacer()

                    ProgressRing(
                        progress: item.progressFraction,
                        lineWidth: 5,
                        color: accentColor,
                        showPercentage: true,
                        size: 56
                    )
                }

                if let total = item.totalEpisodes, total > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(accentColor.opacity(0.1))
                            Capsule()
                                .fill(LinearGradient(
                                    colors: [accentColor, accentColor.opacity(0.6)],
                                    startPoint: .leading, endPoint: .trailing
                                ))
                                .frame(width: geo.size.width * item.progressFraction)
                                .animation(ChronicleAnimations.springLarge, value: item.progressFraction)
                        }
                    }
                    .frame(height: 5)
                }
            }
        }
    }

    // MARK: - Stats
    private var statsSection: some View {
        HStack(spacing: ChronicleSpacing.m) {
            detailStatCell(
                icon: "eye.fill",
                value: "\(item.watchSessions.count)",
                label: "Sessions"
            )
            Divider().frame(height: 40)
            detailStatCell(
                icon: "clock.fill",
                value: watchTimeFormatted,
                label: "Watched"
            )
            if let genres = item.genres.first {
                Divider().frame(height: 40)
                detailStatCell(icon: "tag.fill", value: genres, label: "Genre")
            }
        }
        .padding(ChronicleSpacing.cardPadding)
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }

    private func detailStatCell(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundStyle(accentColor)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var watchTimeFormatted: String {
        let minutes = item.totalWatchTimeMinutes
        if minutes == 0 { return "—" }
        if minutes < 60 { return "\(minutes)m" }
        return String(format: "%.1fh", Double(minutes) / 60)
    }

    // MARK: - Cast
    private func castSection(_ cast: [TMDBMovieDetail.TMDBCastMember]) -> some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Cast").sectionHeader()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ChronicleSpacing.m) {
                    ForEach(cast.prefix(10), id: \.name) { member in
                        CastCard(member: member)
                    }
                }
            }
        }
    }

    // MARK: - Rating
    private var ratingSection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            HStack {
                Text("Your Rating").sectionHeader()
                Spacer()
                Button {
                    withAnimation(ChronicleAnimations.spring) { showEditRating.toggle() }
                } label: {
                    Text(item.rating == nil ? "Rate" : "Edit")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(accentColor)
                }
            }

            if showEditRating {
                VStack(spacing: ChronicleSpacing.m) {
                    InteractiveStarRating(rating: Binding(
                        get: { item.rating ?? 0 },
                        set: { newVal in
                            item.rating = newVal
                            item.updatedAt = .now
                            try? context.save()
                            vm.load(context: context)
                        }
                    ))

                    if let r = item.rating {
                        Text(ratingLabel(r))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(ChronicleSpacing.cardPadding)
                .frame(maxWidth: .infinity)
                .background(Color(uiColor: .secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            } else if let r = item.rating {
                HStack(spacing: ChronicleSpacing.s) {
                    StarRating(rating: r, size: 18)
                    Text(String(format: "%.1f / 5", r))
                        .font(.system(size: 15, weight: .semibold).monospacedDigit())
                    Text("· \(ratingLabel(r))")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Tap “Rate” to give this a score.")
                    .font(.system(size: 14))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func ratingLabel(_ r: Double) -> String {
        switch r {
        case 4.5...: return "Masterpiece"
        case 4.0...: return "Excellent"
        case 3.5...: return "Very Good"
        case 3.0...: return "Good"
        case 2.0...: return "Average"
        default:     return "Poor"
        }
    }

    // MARK: - Watch History
    private var watchHistorySection: some View {
        VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
            Text("Watch History").sectionHeader()

            VStack(spacing: ChronicleSpacing.xs) {
                ForEach(item.watchSessions.sorted { $0.watchedAt > $1.watchedAt }.prefix(10)) { session in
                    WatchSessionRow(session: session, isSerial: item.isSerial)
                    if session.id != item.watchSessions.sorted { $0.watchedAt > $1.watchedAt }.prefix(10).last?.id {
                        Divider().padding(.leading, ChronicleSpacing.m)
                    }
                }
            }
            .background(Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
        }
    }

    // MARK: - Danger zone
    private var dangerZone: some View {
        Button(role: .destructive) {
            showDeleteAlert = true
        } label: {
            Label("Remove from Library", systemImage: "trash")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, ChronicleSpacing.m)
                .background(Color.red.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Cast Card
private struct CastCard: View {
    let member: TMDBMovieDetail.TMDBCastMember

    var body: some View {
        VStack(spacing: ChronicleSpacing.s) {
            AsyncImage(url: APIConfiguration.tmdbPosterURL(member.profilePath)) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Circle()
                    .fill(Color(uiColor: .systemGray5))
                    .overlay(Image(systemName: "person.fill").foregroundStyle(.secondary))
            }
            .frame(width: 60, height: 60)
            .clipShape(Circle())

            Text(member.name)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 68)

            if let character = member.character {
                Text(character)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .frame(width: 68)
            }
        }
    }
}

// MARK: - Watch Session Row
private struct WatchSessionRow: View {
    let session: WatchSession
    let isSerial: Bool

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            Image(systemName: isSerial ? "play.rectangle.fill" : "film.fill")
                .font(.system(size: 14))
                .foregroundStyle(ChronicleColors.entertainment)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                if isSerial, let ep = session.episodeNumber {
                    Text("S\(session.seasonNumber ?? 1)E\(ep)")
                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                } else {
                    Text("Watched")
                        .font(.system(size: 13, weight: .semibold))
                }
                Text(session.watchedAt.relativeLabel)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let dur = session.durationMinutes {
                Text("\(dur)m")
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, ChronicleSpacing.m)
        .padding(.vertical, ChronicleSpacing.s)
    }
}

// MARK: - Log Watch Sheet
private struct LogWatchSheet: View {
    let item: MediaItem
    @Bindable var vm: EntertainmentViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var season  = 1
    @State private var episode = 1

    var body: some View {
        NavigationStack {
            Form {
                if item.isSerial {
                    Section("Episode") {
                        Stepper("Season \(season)", value: $season, in: 1...99)
                        Stepper("Episode \(episode)", value: $episode, in: 1...9999)
                    }
                } else {
                    Section {
                        Text("Log a watch session for “\(item.title)”")
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(item.isSerial ? "Log Episode" : "Log Watch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Log") {
                        if item.isSerial {
                            try? vm.logEpisode(for: item, season: season, episode: episode, context: context)
                        } else {
                            try? vm.logEpisode(for: item, season: nil, episode: nil, context: context)
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(ChronicleColors.entertainment)
                }
            }
            .onAppear {
                let nextEp = item.episodesWatched + 1
                episode = nextEp
            }
        }
    }
}

// MARK: - EntertainmentViewModel toggle favorite
extension EntertainmentViewModel {
    func toggleFavorite(_ item: MediaItem, context: ModelContext) throws {
        item.isFavorite = !item.isFavorite
        item.updatedAt  = .now
        try context.save()
        load(context: context)
    }
}
