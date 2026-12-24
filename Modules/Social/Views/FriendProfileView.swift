import SwiftUI

struct FriendProfileView: View {
    let user: SocialUser
    @State private var friendsVM: FriendsViewModel
    @State private var showChat = false
    @State private var showRemoveAlert = false
    @Environment(\.dismiss) private var dismiss

    private var isFriend: Bool { friendsVM.friends.contains { $0.id == user.id } }

    init(user: SocialUser, friendsVM: FriendsViewModel) {
        self.user = user
        _friendsVM = State(initialValue: friendsVM)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: ChronicleSpacing.xl2) {
                profileHero
                    .padding(.top, ChronicleSpacing.xl)

                statsGrid

                if isFriend {
                    friendActions
                } else {
                    addFriendButton
                }

                Spacer(minLength: 80)
            }
            .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle(user.username)
        .sheet(isPresented: $showChat) {
            NavigationStack {
                ChatView(with: user)
            }
        }
        .alert("Remove \(user.displayName)?", isPresented: $showRemoveAlert) {
            Button("Remove", role: .destructive) {
                Task {
                    await friendsVM.removeFriend(user)
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You'll no longer see each other's activity or be able to message.")
        }
    }

    // MARK: - Profile hero
    private var profileHero: some View {
        VStack(spacing: ChronicleSpacing.l) {
            ZStack {
                AvatarView(user: user, size: 96)

                if user.isOnline {
                    Text("Online")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.green, in: Capsule())
                        .offset(y: 52)
                }
            }
            .padding(.bottom, ChronicleSpacing.xs)

            VStack(spacing: ChronicleSpacing.xs) {
                Text(user.displayName)
                    .font(.system(size: 24, weight: .bold, design: .rounded))

                Text("@\(user.username)")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)

                if let bio = user.bio {
                    Text(bio)
                        .font(.system(size: 14))
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 2)
                }
            }
        }
    }

    // MARK: - Stats grid
    private var statsGrid: some View {
        HStack(spacing: 0) {
            profileStatCell(value: "\(user.level)", label: "Level")
            Divider().frame(height: 36)
            profileStatCell(value: "\(user.xp)", label: "XP")
            Divider().frame(height: 36)
            profileStatCell(value: "–", label: "Books")
            Divider().frame(height: 36)
            profileStatCell(value: "–", label: "Watched")
        }
        .padding(.vertical, ChronicleSpacing.m)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: ChronicleSpacing.cardRadius, style: .continuous))
    }

    private func profileStatCell(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Friend actions
    private var friendActions: some View {
        VStack(spacing: ChronicleSpacing.m) {
            Button {
                showChat = true
            } label: {
                Label("Send Message", systemImage: "message.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(ChronicleColors.social,
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(ScaleButtonStyle())

            Button {
                showRemoveAlert = true
            } label: {
                Text("Remove Friend")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.red.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Add friend button
    private var addFriendButton: some View {
        Button {
            Task {
                await friendsVM.sendRequest(to: user)
            }
        } label: {
            Label("Add Friend", systemImage: "person.badge.plus")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(ChronicleColors.social,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(ScaleButtonStyle())
    }
}
