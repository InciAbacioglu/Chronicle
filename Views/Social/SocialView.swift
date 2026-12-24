import SwiftUI

struct SocialView: View {
    @State private var selectedTab: SocialTab = .feed
    @State private var showDiscovery = false
    @State private var friendsVM    = FriendsViewModel()
    @Environment(AppState.self) private var appState

    enum SocialTab: String, CaseIterable {
        case feed = "Feed", messages = "Messages", friends = "Friends"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Tab selector
                Picker("Social", selection: $selectedTab) {
                    ForEach(SocialTab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                .padding(.vertical, ChronicleSpacing.s)

                // Content
                Group {
                    switch selectedTab {
                    case .feed:     SocialFeedView(friendsVM: friendsVM)
                    case .messages: MessagesListView(friendsVM: friendsVM)
                    case .friends:  FriendsListView(friendsVM: friendsVM)
                    }
                }
                .transition(.opacity)
                .animation(ChronicleAnimations.easeStandard, value: selectedTab)
            }
            .navigationTitle("Social")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showDiscovery = true } label: {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 16, weight: .medium))
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 90) }
            .sheet(isPresented: $showDiscovery) {
                DiscoverySheet(friendsVM: friendsVM)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(ChronicleSpacing.largeRadius)
            }
            .task { await friendsVM.loadFriends() }
        }
    }
}

// MARK: - Feed
private struct SocialFeedView: View {
    let friendsVM: FriendsViewModel

    var body: some View {
        if friendsVM.friends.isEmpty {
            EmptyStateView.social()
                .padding(.bottom, 90)
        } else {
            ScrollView {
                LazyVStack(spacing: ChronicleSpacing.m) {
                    ForEach(friendsVM.friends) { friend in
                        FeedActivityCard(user: friend)
                            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                    }
                }
                .padding(.vertical, ChronicleSpacing.m)
                .padding(.bottom, 90)
            }
        }
    }
}

// MARK: - Feed activity card
private struct FeedActivityCard: View {
    let user: SocialUser

    var body: some View {
        HStack(alignment: .top, spacing: ChronicleSpacing.m) {
            AvatarView(user: user, size: 40)

            VStack(alignment: .leading, spacing: ChronicleSpacing.xs) {
                HStack(spacing: 4) {
                    Text(user.displayName)
                        .font(.system(size: 14, weight: .semibold))
                    Text("· just now")
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                }
                Text("📚 Added a new book to their library")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}

// MARK: - Messages List
private struct MessagesListView: View {
    let friendsVM: FriendsViewModel
    @State private var selectedUser: SocialUser? = nil

    var body: some View {
        if friendsVM.friends.isEmpty {
            EmptyStateView.messages()
                .padding(.bottom, 90)
        } else {
            List(friendsVM.friends) { friend in
                NavigationLink(destination: ChatView(with: friend)) {
                    HStack(spacing: ChronicleSpacing.m) {
                        AvatarView(user: friend, size: 48)

                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(friend.displayName)
                                    .font(.system(size: 15, weight: .semibold))
                                Spacer()
                                Text("Now")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.tertiary)
                            }
                            Text("Tap to start chatting…")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, ChronicleSpacing.xs)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 90) }
        }
    }
}

// MARK: - Friends List
private struct FriendsListView: View {
    @Bindable var friendsVM: FriendsViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: ChronicleSpacing.xl2) {

                // Pending requests
                if !friendsVM.pendingRequests.isEmpty {
                    VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                        HStack {
                            Text("Requests").sectionHeader()
                            Spacer()
                            Text("\(friendsVM.pendingRequests.count)")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(ChronicleColors.social, in: Capsule())
                        }
                        .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                        VStack(spacing: ChronicleSpacing.s) {
                            ForEach(friendsVM.pendingRequests) { request in
                                FriendRequestCard(request: request) {
                                    Task { await friendsVM.acceptRequest(request) }
                                } onDecline: {
                                    Task { await friendsVM.declineRequest(request) }
                                }
                                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                            }
                        }
                    }
                }

                // Friends
                VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                    HStack {
                        Text("Friends").sectionHeader()
                        Spacer()
                        Text("\(friendsVM.friends.count)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.quaternary)
                    }
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                    if friendsVM.friends.isEmpty {
                        EmptyStateView(
                            icon: "person.2",
                            title: "No friends yet",
                            message: "Use the + button above to find people you know on Chronicle.",
                            accentColor: ChronicleColors.social
                        )
                    } else {
                        VStack(spacing: ChronicleSpacing.s) {
                            ForEach(friendsVM.friends) { friend in
                                NavigationLink(destination: FriendProfileView(user: friend, friendsVM: friendsVM)) {
                                    FriendRow(user: friend)
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                                .slideIn()
                            }
                        }
                    }
                }
            }
            .padding(.top, ChronicleSpacing.m)
            .padding(.bottom, 90)
        }
    }
}

// MARK: - Friend Row
private struct FriendRow: View {
    let user: SocialUser

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            AvatarView(user: user, size: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(user.displayName)
                    .font(.system(size: 15, weight: .semibold))
                Text("@\(user.username)")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("Lv.\(user.level)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(ChronicleColors.social)
                if user.isOnline {
                    Text("online")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.green)
                }
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.quaternary)
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}

// MARK: - Friend Request Card
private struct FriendRequestCard: View {
    let request: FriendRequest
    let onAccept: () -> Void
    let onDecline: () -> Void

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            AvatarView(user: request.sender, size: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(request.sender.displayName)
                    .font(.system(size: 15, weight: .semibold))
                Text("@\(request.sender.username)")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Text(request.sentAt.relativeLabel)
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            HStack(spacing: ChronicleSpacing.s) {
                Button(action: onAccept) {
                    Text("Accept")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(ChronicleColors.social, in: Capsule())
                }
                .buttonStyle(.plain)

                Button(action: onDecline) {
                    Text("Decline")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color(uiColor: .systemFill), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(ChronicleSpacing.cardPadding)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }
}

// MARK: - Discovery Sheet
private struct DiscoverySheet: View {
    @Bindable var friendsVM: FriendsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ChronicleSpacing.xl2) {
                    // QR code section
                    VStack(spacing: ChronicleSpacing.m) {
                        Text("Your Chronicle Code")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))

                        ZStack {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                                .frame(width: 200, height: 200)

                            VStack(spacing: ChronicleSpacing.s) {
                                Image(systemName: "qrcode")
                                    .font(.system(size: 72))
                                    .foregroundStyle(ChronicleColors.social)
                                Text("chronicle://add/me")
                                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        Text("Let friends scan this to add you instantly.")
                            .font(ChronicleTypography.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, ChronicleSpacing.xl)

                    Divider()
                        .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                    // Search by username
                    VStack(alignment: .leading, spacing: ChronicleSpacing.m) {
                        Text("Find by Username")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                            .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                        HStack {
                            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                            TextField("@username", text: $friendsVM.searchQuery)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .onChange(of: friendsVM.searchQuery) { _, _ in
                                    friendsVM.onSearchChange()
                                }
                            if friendsVM.isSearching { ProgressView().scaleEffect(0.8) }
                        }
                        .padding(ChronicleSpacing.m)
                        .background(Color(uiColor: .secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(.horizontal, ChronicleSpacing.pageHorizontal)

                        // Results
                        if !friendsVM.searchResults.isEmpty {
                            VStack(spacing: ChronicleSpacing.xs) {
                                ForEach(friendsVM.searchResults) { user in
                                    HStack(spacing: ChronicleSpacing.m) {
                                        AvatarView(user: user, size: 40)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(user.displayName)
                                                .font(.system(size: 15, weight: .semibold))
                                            Text("@\(user.username)")
                                                .font(.system(size: 12)).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Button {
                                            Task { await friendsVM.sendRequest(to: user) }
                                        } label: {
                                            Image(systemName: "person.badge.plus")
                                                .foregroundStyle(ChronicleColors.social)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(ChronicleSpacing.m)
                                    .background(Color(uiColor: .secondarySystemGroupedBackground),
                                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                            }
                            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                        }
                    }

                    Spacer(minLength: 40)
                }
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Find Friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
