import Foundation
import SwiftUI

// MARK: - Reading

public enum ReadingStatus: String, Codable, CaseIterable, Identifiable {
    case wantToRead = "wantToRead"
    case reading    = "reading"
    case read       = "read"
    case dnf        = "dnf"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .wantToRead: return "Want to Read"
        case .reading:    return "Reading"
        case .read:       return "Read"
        case .dnf:        return "Did Not Finish"
        }
    }

    public var icon: String {
        switch self {
        case .wantToRead: return "bookmark"
        case .reading:    return "book"
        case .read:       return "checkmark.circle.fill"
        case .dnf:        return "xmark.circle"
        }
    }

    public var color: Color {
        switch self {
        case .wantToRead: return .secondary
        case .reading:    return ChronicleColors.books
        case .read:       return .green
        case .dnf:        return .red
        }
    }
}

public enum NoteType: String, Codable, CaseIterable, Identifiable {
    case note      = "note"
    case quote     = "quote"
    case question  = "question"
    case highlight = "highlight"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .note:      return "Note"
        case .quote:     return "Quote"
        case .question:  return "Question"
        case .highlight: return "Highlight"
        }
    }

    public var icon: String {
        switch self {
        case .note:      return "note.text"
        case .quote:     return "quote.bubble"
        case .question:  return "questionmark.bubble"
        case .highlight: return "highlighter"
        }
    }
}

// MARK: - Entertainment

public enum MediaType: String, Codable, CaseIterable, Identifiable {
    case movie  = "movie"
    case tvShow = "tvShow"
    case anime  = "anime"
    case manga  = "manga"
    case game   = "game"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .movie:  return "Movie"
        case .tvShow: return "TV Show"
        case .anime:  return "Anime"
        case .manga:  return "Manga"
        case .game:   return "Game"
        }
    }

    public var icon: String {
        switch self {
        case .movie:  return "film"
        case .tvShow: return "tv"
        case .anime:  return "sparkles.tv"
        case .manga:  return "books.vertical"
        case .game:   return "gamecontroller"
        }
    }

    public var moduleColor: Color {
        ChronicleColors.entertainment
    }
}

public enum WatchStatus: String, Codable, CaseIterable, Identifiable {
    case planToWatch = "planToWatch"
    case watching    = "watching"
    case completed   = "completed"
    case dropped     = "dropped"
    case paused      = "paused"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .planToWatch: return "Plan to Watch"
        case .watching:    return "Watching"
        case .completed:   return "Completed"
        case .dropped:     return "Dropped"
        case .paused:      return "On Hold"
        }
    }

    public var icon: String {
        switch self {
        case .planToWatch: return "clock"
        case .watching:    return "play.fill"
        case .completed:   return "checkmark.circle.fill"
        case .dropped:     return "xmark.circle"
        case .paused:      return "pause.circle"
        }
    }

    public var color: Color {
        switch self {
        case .planToWatch: return .secondary
        case .watching:    return ChronicleColors.entertainment
        case .completed:   return .green
        case .dropped:     return .red
        case .paused:      return .orange
        }
    }
}

// MARK: - Journal

public enum MoodType: String, Codable, CaseIterable, Identifiable {
    case great    = "great"
    case good     = "good"
    case okay     = "okay"
    case bad      = "bad"
    case terrible = "terrible"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .great:    return "Great"
        case .good:     return "Good"
        case .okay:     return "Okay"
        case .bad:      return "Bad"
        case .terrible: return "Terrible"
        }
    }

    public var emoji: String {
        switch self {
        case .great:    return "😄"
        case .good:     return "🙂"
        case .okay:     return "😐"
        case .bad:      return "😕"
        case .terrible: return "😢"
        }
    }

    public var intensity: Double {
        switch self {
        case .great:    return 1.0
        case .good:     return 0.75
        case .okay:     return 0.5
        case .bad:      return 0.25
        case .terrible: return 0.0
        }
    }

    public var color: Color {
        ChronicleColors.mood(for: intensity)
    }
}

public enum AttachmentType: String, Codable, CaseIterable, Identifiable {
    case photo   = "photo"
    case voice   = "voice"
    case drawing = "drawing"

    public var id: String { rawValue }
}

// MARK: - Habits

public enum HabitFrequency: String, Codable, CaseIterable, Identifiable {
    case daily   = "daily"
    case weekly  = "weekly"
    case custom  = "custom"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .daily:  return "Daily"
        case .weekly: return "Weekly"
        case .custom: return "Custom Days"
        }
    }
}

// MARK: - Goals

public enum GoalStatus: String, Codable, CaseIterable, Identifiable {
    case active    = "active"
    case completed = "completed"
    case paused    = "paused"
    case failed    = "failed"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .active:    return "Active"
        case .completed: return "Completed"
        case .paused:    return "Paused"
        case .failed:    return "Failed"
        }
    }

    public var color: Color {
        switch self {
        case .active:    return ChronicleColors.goals
        case .completed: return .green
        case .paused:    return .orange
        case .failed:    return .red
        }
    }
}

// MARK: - Focus

public enum FocusType: String, Codable, CaseIterable, Identifiable {
    case pomodoro = "pomodoro"
    case deepWork = "deepWork"
    case study    = "study"
    case custom   = "custom"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .pomodoro: return "Pomodoro"
        case .deepWork: return "Deep Work"
        case .study:    return "Study"
        case .custom:   return "Custom"
        }
    }

    public var icon: String {
        switch self {
        case .pomodoro: return "timer"
        case .deepWork: return "brain.head.profile"
        case .study:    return "books.vertical"
        case .custom:   return "slider.horizontal.3"
        }
    }

    public var defaultDuration: Int {
        switch self {
        case .pomodoro: return 25 * 60
        case .deepWork: return 90 * 60
        case .study:    return 50 * 60
        case .custom:   return 30 * 60
        }
    }
}

// MARK: - Second Brain

public enum BrainItemType: String, Codable, CaseIterable, Identifiable {
    case note      = "note"
    case idea      = "idea"
    case link      = "link"
    case quote     = "quote"
    case resource  = "resource"
    case wishlist  = "wishlist"
    case travel    = "travel"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .note:     return "Note"
        case .idea:     return "Idea"
        case .link:     return "Link"
        case .quote:    return "Quote"
        case .resource: return "Resource"
        case .wishlist: return "Wishlist"
        case .travel:   return "Travel"
        }
    }

    public var icon: String {
        switch self {
        case .note:     return "note.text"
        case .idea:     return "lightbulb"
        case .link:     return "link"
        case .quote:    return "quote.bubble"
        case .resource: return "books.vertical"
        case .wishlist: return "heart"
        case .travel:   return "airplane"
        }
    }
}

// MARK: - Timeline

public enum TimelineEventType: String, Codable, CaseIterable, Identifiable {
    case bookStarted       = "bookStarted"
    case bookFinished      = "bookFinished"
    case bookRated         = "bookRated"
    case readingSession    = "readingSession"
    case movieWatched      = "movieWatched"
    case showCompleted     = "showCompleted"
    case episodeWatched    = "episodeWatched"
    case journalEntry      = "journalEntry"
    case habitCompleted    = "habitCompleted"
    case habitStreak       = "habitStreak"
    case mediaAdded        = "mediaAdded"
    case goalCreated       = "goalCreated"
    case goalCompleted     = "goalCompleted"
    case milestone         = "milestone"
    case focusSession      = "focusSession"
    case brainItem         = "brainItem"
    case achievementEarned = "achievementEarned"
    case xpEarned          = "xpEarned"

    public var id: String { rawValue }

    public var moduleID: String {
        switch self {
        case .bookStarted, .bookFinished, .bookRated, .readingSession:
            return "books"
        case .mediaAdded, .movieWatched, .showCompleted, .episodeWatched:
            return "entertainment"
        case .journalEntry:
            return "journal"
        case .habitCompleted, .habitStreak:
            return "habits"
        case .goalCreated, .goalCompleted, .milestone:
            return "goals"
        case .focusSession:
            return "focus"
        case .brainItem:
            return "brain"
        case .achievementEarned, .xpEarned:
            return "gamification"
        }
    }

    public var icon: String {
        switch self {
        case .bookStarted:       return "book"
        case .bookFinished:      return "book.closed.fill"
        case .bookRated:         return "star.fill"
        case .readingSession:    return "text.book.closed"
        case .mediaAdded:        return "plus.rectangle.on.rectangle"
        case .movieWatched:      return "film.fill"
        case .showCompleted:     return "tv.fill"
        case .episodeWatched:    return "play.rectangle.fill"
        case .journalEntry:      return "pencil.and.outline"
        case .habitCompleted:    return "checkmark.circle.fill"
        case .habitStreak:       return "flame.fill"
        case .goalCreated:       return "target"
        case .goalCompleted:     return "trophy.fill"
        case .milestone:         return "flag.fill"
        case .focusSession:      return "timer"
        case .brainItem:         return "lightbulb.fill"
        case .achievementEarned: return "rosette"
        case .xpEarned:          return "sparkles"
        }
    }
}
