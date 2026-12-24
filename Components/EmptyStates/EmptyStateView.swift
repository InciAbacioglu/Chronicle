import SwiftUI

/// Consistent empty-state display — always shows what to do next.
struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var accentColor: Color = Color(hex: "6366F1")
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil
    var secondaryLabel: String? = nil
    var secondaryAction: (() -> Void)? = nil

    @State private var iconAnimating = false

    var body: some View {
        VStack(spacing: ChronicleSpacing.xl2) {
            Spacer()

            // Animated icon
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.08))
                    .frame(width: 100, height: 100)

                Circle()
                    .stroke(accentColor.opacity(0.15), lineWidth: 1)
                    .frame(width: 100, height: 100)
                    .scaleEffect(iconAnimating ? 1.15 : 1)
                    .opacity(iconAnimating ? 0 : 0.8)
                    .animation(
                        .easeOut(duration: 1.8).repeatForever(autoreverses: false),
                        value: iconAnimating
                    )

                Image(systemName: icon)
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(accentColor)
                    .symbolEffect(.bounce, options: .repeat(3).speed(0.5))
            }
            .onAppear { iconAnimating = true }

            // Text
            VStack(spacing: ChronicleSpacing.s) {
                Text(title)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(ChronicleTypography.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
            .padding(.horizontal, ChronicleSpacing.xl3)

            // Actions
            VStack(spacing: ChronicleSpacing.m) {
                if let label = actionLabel, let act = action {
                    Button(action: {
                        ChronicleAnimations.impact()
                        act()
                    }) {
                        Label(label, systemImage: "plus")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, ChronicleSpacing.xl2)
                            .padding(.vertical, ChronicleSpacing.m)
                            .background(accentColor, in: Capsule())
                    }
                    .buttonStyle(ScaleButtonStyle())
                }

                if let label = secondaryLabel, let act = secondaryAction {
                    Button(label, action: act)
                        .font(ChronicleTypography.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
    }
}

// MARK: - Preset empty states
extension EmptyStateView {
    static func books(onAdd: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            icon: "book.closed",
            title: "Your library awaits",
            message: "Add your first book to start tracking your reading journey.",
            accentColor: ChronicleColors.books,
            actionLabel: "Add a Book",
            action: onAdd
        )
    }

    static func entertainment(onAdd: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            icon: "film",
            title: "Nothing tracked yet",
            message: "Log the movies and shows you watch to build your entertainment history.",
            accentColor: ChronicleColors.entertainment,
            actionLabel: "Log Something",
            action: onAdd
        )
    }

    static func journal(onAdd: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            icon: "pencil.and.outline",
            title: "Start your story",
            message: "Write your first journal entry and begin capturing your life.",
            accentColor: ChronicleColors.journal,
            actionLabel: "Write Today's Entry",
            action: onAdd
        )
    }

    static func habits(onAdd: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            icon: "flame",
            title: "Build your first habit",
            message: "Habits compound over time. Start small, stay consistent.",
            accentColor: ChronicleColors.habits,
            actionLabel: "Create a Habit",
            action: onAdd
        )
    }

    static func timeline() -> EmptyStateView {
        EmptyStateView(
            icon: "sparkles.rectangle.stack",
            title: "Your timeline starts here",
            message: "Add books, log watches, write journal entries — everything will appear in your timeline.",
            accentColor: Color(hex: "6366F1")
        )
    }

    static func social() -> EmptyStateView {
        EmptyStateView(
            icon: "person.2",
            title: "Find your people",
            message: "Connect with friends and share your favorite books, movies, and moments.",
            accentColor: ChronicleColors.social,
            actionLabel: "Find Friends",
            action: {}
        )
    }

    static func messages() -> EmptyStateView {
        EmptyStateView(
            icon: "bubble.left.and.bubble.right",
            title: "No conversations yet",
            message: "Send a message to a friend to start chatting.",
            accentColor: ChronicleColors.social
        )
    }
}
