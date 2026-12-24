import SwiftUI
import Observation

@Observable
@MainActor
final class ChatViewModel {

    var messages: [ChronicleMessage] = []
    var draftText  = ""
    var isLoading  = false
    var isTyping   = false          // other person typing

    let conversation: SocialUser
    private var listenerHandle: Any? = nil  // Firebase listener token placeholder

    init(with user: SocialUser) {
        self.conversation = user
    }

    // MARK: - Lifecycle

    func startListening() {
        isLoading = true
        // TODO: Firebase Realtime Database / Firestore listener
        // Path: chats/{conversationID}/messages
        //
        // Example Firebase pattern:
        // let ref = Database.database().reference()
        //     .child("chats").child(conversationID).child("messages")
        // listenerHandle = ref.observe(.value) { [weak self] snapshot in ... }
        //
        // For now, load mock data
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            messages = mockMessages
            markMessagesRead()
            isLoading = false
        }
    }

    func stopListening() {
        // TODO: Firebase: remove listener using listenerHandle
        listenerHandle = nil
    }

    // MARK: - Send

    func sendMessage() {
        let text = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        let msg = ChronicleMessage(
            id: UUID().uuidString,
            senderID: FriendsViewModel.currentUserID,
            senderName: "You",
            text: text,
            sentAt: .now,
            isRead: false
        )
        withAnimation(ChronicleAnimations.spring) {
            messages.append(msg)
        }
        draftText = ""
        ChronicleAnimations.impact(.light)

        // TODO: Firebase Realtime Database push
        // Database.database().reference()
        //     .child("chats").child(conversationID).child("messages")
        //     .childByAutoId().setValue(msg.firebaseDict)
    }

    // MARK: - Read receipts

    func markMessagesRead() {
        for i in messages.indices where !messages[i].isFromMe {
            messages[i].isRead = true
        }
        // TODO: Firebase: update isRead on each message document
    }

    var unreadCount: Int { messages.filter { !$0.isFromMe && !$0.isRead }.count }

    // MARK: - Mock messages (replace with Firebase)

    private var mockMessages: [ChronicleMessage] {
        let them = conversation.id
        return [
            ChronicleMessage(id: "m1", senderID: them, senderName: conversation.displayName,
                             text: "Hey! Have you read anything good lately? 📚", sentAt: Date(timeIntervalSinceNow: -3600)),
            ChronicleMessage(id: "m2", senderID: FriendsViewModel.currentUserID, senderName: "You",
                             text: "Just finished Project Hail Mary — absolutely loved it!", sentAt: Date(timeIntervalSinceNow: -3500)),
            ChronicleMessage(id: "m3", senderID: them, senderName: conversation.displayName,
                             text: "That's on my list! I'm still working through Dune.", sentAt: Date(timeIntervalSinceNow: -3400)),
            ChronicleMessage(id: "m4", senderID: FriendsViewModel.currentUserID, senderName: "You",
                             text: "Classic. Take your time with it — it's worth every page 🪐", sentAt: Date(timeIntervalSinceNow: -3300)),
        ]
    }
}
