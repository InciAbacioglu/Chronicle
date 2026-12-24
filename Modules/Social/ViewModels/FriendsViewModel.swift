import SwiftUI
import Observation

// MARK: - Social DTOs

struct SocialUser: Identifiable, Hashable {
    let id: String
    var username: String
    var displayName: String
    var avatarURL: String?
    var xp: Int
    var level: Int
    var bio: String?
    var isOnline: Bool = false

    var initials: String { displayName.initials }
}

struct FriendRequest: Identifiable {
    let id: String
    let sender: SocialUser
    let sentAt: Date
}

struct ChronicleMessage: Identifiable {
    let id: String
    let senderID: String
    let senderName: String
    var text: String
    let sentAt: Date
    var isRead: Bool = false

    @MainActor var isFromMe: Bool { senderID == FriendsViewModel.currentUserID }
}

// MARK: - Friends View Model

@Observable
@MainActor
final class FriendsViewModel {

    // TODO: Replace with actual Firebase Auth UID
    static var currentUserID: String = "me"

    var friends: [SocialUser]       = []
    var pendingRequests: [FriendRequest] = []
    var searchResults: [SocialUser] = []
    var searchQuery    = ""
    var isSearching    = false
    var errorMessage: String? = nil

    private var searchTask: Task<Void, Never>?

    // MARK: - Load

    func loadFriends() async {
        // TODO: Replace with Firebase Firestore fetch
        // Firestore: users/{uid}/friends collection
        friends = mockFriends
        pendingRequests = mockRequests
    }

    // MARK: - Search

    func onSearchChange() {
        searchTask?.cancel()
        guard !searchQuery.isBlank, searchQuery.count >= 2 else {
            searchResults = []; return
        }
        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await searchUsers(query: searchQuery)
        }
    }

    func searchUsers(query: String) async {
        isSearching = true
        defer { isSearching = false }

        // TODO: Replace with Firebase Firestore query
        // db.collection("users").whereField("username", isGreaterThanOrEqualTo: query)
        try? await Task.sleep(for: .milliseconds(600))
        searchResults = mockFriends.filter {
            $0.username.localizedCaseInsensitiveContains(query) ||
            $0.displayName.localizedCaseInsensitiveContains(query)
        }
    }

    // MARK: - Friend requests

    func sendRequest(to user: SocialUser) async {
        // TODO: Firebase: create document in users/{uid}/friend_requests/{targetUID}
        ChronicleAnimations.notification(.success)
    }

    func acceptRequest(_ request: FriendRequest) async {
        pendingRequests.removeAll { $0.id == request.id }
        friends.append(request.sender)
        ChronicleAnimations.notification(.success)
        // TODO: Firebase: move to friends collection, delete request
    }

    func declineRequest(_ request: FriendRequest) async {
        pendingRequests.removeAll { $0.id == request.id }
        // TODO: Firebase: delete request document
    }

    func removeFriend(_ user: SocialUser) async {
        friends.removeAll { $0.id == user.id }
        // TODO: Firebase: delete from both users' friends collections
    }

    // MARK: - Mock data (replace with Firebase in production)

    private var mockFriends: [SocialUser] = [
        SocialUser(id: "u1", username: "alex.reads", displayName: "Alex K.",   xp: 4200, level: 8,  bio: "📚 Reading everything"),
        SocialUser(id: "u2", username: "maya.watch", displayName: "Maya T.",   xp: 7800, level: 12, bio: "🎬 Cinema lover", isOnline: true),
        SocialUser(id: "u3", username: "dev.journal", displayName: "Dev P.",   xp: 2100, level: 5),
    ]

    private var mockRequests: [FriendRequest] = [
        FriendRequest(
            id: "r1",
            sender: SocialUser(id: "u4", username: "jamie.habits", displayName: "Jamie R.", xp: 3300, level: 7),
            sentAt: Calendar.current.date(byAdding: .hour, value: -2, to: .now)!
        )
    ]
}
