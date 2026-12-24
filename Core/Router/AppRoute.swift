import Foundation

/// All navigable destinations in the app.
/// Use NavigationStack path with these values.
enum AppRoute: Hashable {

    // MARK: - Books
    case bookDetail(id: UUID)
    case bookSearch
    case bookReadingSessions(bookID: UUID)
    case bookNotes(bookID: UUID)
    case bookAnalytics

    // MARK: - Entertainment
    case mediaDetail(id: UUID)
    case mediaSearch(type: MediaType)
    case entertainmentAnalytics

    // MARK: - Journal
    case journalEntry(id: UUID)
    case journalCalendar
    case moodTimeline

    // MARK: - Habits
    case habitDetail(id: UUID)
    case habitEdit(id: UUID?)            // nil = new habit

    // MARK: - Goals
    case goalDetail(id: UUID)
    case goalEdit(id: UUID?)             // nil = new goal

    // MARK: - Focus
    case focusSession
    case focusHistory

    // MARK: - Second Brain
    case brainItemDetail(id: UUID)

    // MARK: - Social
    case friendProfile(uid: String)
    case chat(conversationID: String)
    case friendRequests
    case discovery

    // MARK: - Profile
    case lifeStats
    case achievements
    case wrapped(year: Int)
    case settings
    case appearanceSettings
    case notificationSettings
    case privacySettings
    case accountSettings
    case moduleSettings
    case exportData

    // MARK: - Timeline
    case timelineEventDetail(id: UUID)
}
