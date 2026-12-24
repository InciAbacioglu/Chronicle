# Chronicle — Developer Guide

> Personal Life Operating System for iPhone. Track books, entertainment, journal, habits, goals, focus, and your second brain — all in one SwiftUI app. Data stays on the device; there is no account.

---

## Quick Start

```bash
# 1. Install XcodeGen
brew install xcodegen

# 2. Generate the Xcode project
cd Chronicle
xcodegen generate

# 3. Open in Xcode
open Chronicle.xcodeproj

# 4. Run on an iPhone simulator (iOS 17.0 minimum). No keys needed.
# 5. Unit tests: Cmd-U
```

---

## Architecture

```
App/                 # @main entry, notification delegate
Core/
├── Features.swift   # Switches for unfinished parts (accounts, social)
├── AppState.swift   # @Observable global state (tabs, theme, lock, enabled modules)
├── DI/              # DependencyContainer
└── Router/          # AppRouter: chronicle:// links, LibrarySegment, FocusRequest
Models/              # Enums and SwiftData @Model classes
Modules/             # One folder per feature (Views + ViewModels)
Services/
├── Networking/      # Open Library, TVmaze + Wikipedia, AniList; optional Google Books, TMDB
├── Persistence/     # Container, launch repairs, backup, widget snapshot
├── Notifications/   # Habit reminders, end of a focus session
└── Gamification/    # XP, achievements, daily quests
Shared/              # Compiled into the app AND the widget extension
Widgets/             # Widget extension: widgets + focus Live Activity UI
LiveActivities/      # FocusActivityManager (app side)
AppIntents/          # Siri and Shortcuts
AI/                  # InsightsEngine + InsightsView (local rules)
Views/               # Timeline, Library, Capture, Me, Settings, Charts
Design/ Components/ Extensions/ Authentication/ Resources/
Tests/Unit/          # ChronicleTests
project.yml          # The Xcode project is generated from this
```

### Pattern: MVVM

```
View → ViewModel (@Observable) → SwiftData / API service
```

- **Views** own `@State private var vm = SomeViewModel()`
- **ViewModels** are `@Observable @MainActor final class`
- **Never** use `@StateObject`, `@ObservedObject`, or `@EnvironmentObject` — use `@Observable` everywhere
- **Bindings** from parent to child: use `@Bindable var vm: SomeViewModel`
- **SwiftData context** is always injected via `@Environment(\.modelContext)`

---

## SwiftData Rules

```swift
// ✅ Correct model access pattern
@Environment(\.modelContext) private var context

// ✅ Fetch with FetchDescriptor
items = try context.fetch(FetchDescriptor<Book>(
    sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
))

// ❌ NEVER store [String: String] — SwiftData doesn't support it
// ✅ Use parallel arrays instead
var metadataKeys:   [String] = []
var metadataValues: [String] = []

// ✅ External storage for large data
@Attribute(.externalStorage) var coverData: Data?

// ✅ Cascade delete relationships
@Relationship(deleteRule: .cascade) var sessions: [ReadingSession]
```

**Attach children through the parent.** Setting `habitID` on a `HabitCompletion` is not enough; use
`habit.completions.append(completion)`, or it won't show up in the relationship. The same goes for
sessions, notes and milestones. `Persistence.repairOrphans` fixes records from older builds.

**Deleting an item** also needs `context.deleteTimelineEvents(for: item.id)`.

**Adding a field or model:** also add it to `BackupService`, or it is lost in backups, and to
`Persistence.models`.

### All SwiftData Models

| Model | Key Fields |
|---|---|
| `UserProfile` | xp, level, streakDays, username, displayName |
| `Book` | title, authors, currentPage, pageCount, status (ReadingStatus) |
| `ReadingSession` | startPage, endPage, startedAt, endedAt |
| `BookNote` | content, type (NoteType), page |
| `MediaItem` | title, type (MediaType), status (WatchStatus), episodesWatched |
| `WatchSession` | episodeNumber, seasonNumber, durationMinutes |
| `JournalEntry` | date, content, mood (MoodType.rawValue), moodIntensity |
| `JournalAttachment` | data (externalStorage), mimeType |
| `Habit` | name, icon, colorHex, streak, totalCompletions |
| `HabitCompletion` | completedAt, count |
| `Goal` | title, progressValue, deadline, milestones |
| `Milestone` | title, isCompleted, completedAt, order |
| `FocusSession` | plannedDuration (seconds), actualDuration, wasCompleted |
| `BrainItem` | title, type (BrainItemType), content, url, tags, isPinned |
| `TimelineEvent` | date, eventType, sourceModuleID, title, subtitle |
| `Achievement` | achievementID, unlockedAt |
| `DailyQuest` | questType, targetValue, currentValue, xpReward |

---

## Design System

### Colors
```swift
ChronicleColors.books          // #F59E0B amber
ChronicleColors.entertainment  // #3B82F6 blue
ChronicleColors.journal        // #10B981 emerald
ChronicleColors.habits         // #8B5CF6 violet
ChronicleColors.goals          // #EF4444 red
ChronicleColors.focus          // #F97316 orange
ChronicleColors.social         // #EC4899 pink
ChronicleColors.brain          // #06B6D4 cyan
```

### Spacing (4pt grid)
```swift
ChronicleSpacing.xs    // 4
ChronicleSpacing.s     // 8
ChronicleSpacing.m     // 12
ChronicleSpacing.l     // 16
ChronicleSpacing.xl    // 20
ChronicleSpacing.xl2   // 24
ChronicleSpacing.xl3   // 32

ChronicleSpacing.pageHorizontal  // 20 — standard page edge padding
ChronicleSpacing.cardPadding     // 16 — inside card padding
ChronicleSpacing.cardRadius      // 16 — card corner radius
ChronicleSpacing.largeRadius     // 28 — sheet corner radius
```

### Animations
```swift
ChronicleAnimations.spring        // .35s response, .75 damping — standard
ChronicleAnimations.springLarge   // .45s — for large layout changes
ChronicleAnimations.springBouncy  // for checkmarks, add buttons
ChronicleAnimations.easeStandard  // .25s easeInOut — tab transitions

// Haptics
ChronicleAnimations.impact()             // medium impact
ChronicleAnimations.impact(.light)       // light
ChronicleAnimations.notification(.success)
ChronicleAnimations.selection()
```

### View Modifiers
```swift
.sectionHeader()          // Text style for section labels
.slideIn()                // Entrance animation for list items
.shimmer()                // Skeleton loading shimmer
.chronicleCard()          // Quick card background
```

---

## Module Anatomy

Every module follows this structure:

```
Modules/SomeModule/
├── Views/
│   ├── SomeHomeView.swift        # NavigationStack + full feature UI
│   └── SomeDetailView.swift      # Detail screen (NavigationDestination)
├── ViewModels/
│   └── SomeViewModel.swift       # @Observable @MainActor
└── (Models/ — only if module-specific, otherwise in Models/Local/)
```

### Adding a new module

1. Create the module directory structure above
2. Add a case to `LibrarySegment` in `Core/Router/AppRouter.swift` (label, icon, color)
3. Add its home view to the switch in `LibraryView`, and its form to `CaptureDetailSheet`
4. Add its models to `Persistence.models` and `BackupService`

---

## API Keys

Every search works without a key. Two optional ones add more results:

| Service | Key name | Adds |
|---|---|---|
| TMDB | `TMDB_API_KEY` | Film posters, cast, trending lists |
| Google Books | `GOOGLE_BOOKS_KEY` | Google results before Open Library |

Set them in the Xcode scheme's environment variables, or as build settings for a release build.
`APIConfiguration` returns `nil` when a key is missing. Never commit a key.

---

## External Services

```swift
OpenLibraryService.shared.search(query:offset:)  // books, no key
OpenMediaService.shared.searchShows(query:)      // TVmaze, no key
OpenMediaService.shared.searchMovies(query:)     // Wikipedia, no key
AniListService.shared.searchAnime(query:)        // no key
TMDBService.shared / GoogleBooksService.shared   // only when isConfigured
```

Show errors as errors, not as "No results", and always offer "Add by hand".

---

## Gamification

XP is awarded via `XPService.shared`:

```swift
// In a ViewModel, after a successful action:
if let profile = context.userProfile {
    XPService.shared.award(.bookFinished, to: profile, context: context)
    XPService.shared.checkBooksAchievements(totalCount: vm.books.count, readCount: vm.readCount, profile: profile, context: context)
}
```

Pay once: check `context.hasTimelineEvent(_:for:)` before paying for something that can be reopened and
finished again, and call `XPService.shared.revoke` when an action is undone.

### XP Award Table
| Action | XP |
|---|---|
| Book added | 10 |
| Book finished | 50 |
| Reading session | 5 |
| Episode logged | 8 |
| Movie watched | 20 |
| Show completed | 40 |
| Journal entry | 15 |
| Habit completed | 10 |
| Habit 7-day streak | 30 |
| Habit 30-day streak | 150 |
| Milestone completed | 20 |
| Goal completed | 100 |
| Focus 25min | 20 |
| Focus 90min | 80 |
| Brain item added | 5 |
| Perfect day | 75 |

Level formula: **L1=0, L2=100, L3=220, ...** (each level +20% more XP)

---

## Accounts and social (switched off)

`Modules/Social`, `Views/Social` and the sign-in screens are a prototype with sample data. The mock
sign-in accepts anything. They are hidden by `Features.accounts` and `Features.social`; don't turn
these on in a release before there is a real backend. If you do, PRIVACY.md and the App Store privacy
answers have to change too.

---

## Widgets

The app writes a small `WidgetSnapshot` (JSON) to the App Group `group.com.inciabacioglu.chronicle`,
and the widgets only read that. The database itself stays in the app's own container, so journal text
never reaches the extension, and private entries are left out of the snapshot.

`WidgetSnapshotWriter.write(context:)` runs when the app goes to the background and after Siri actions.

---

## Live Activities

`FocusViewModel` drives `FocusActivityManager`; the UI is `Widgets/FocusLiveActivity.swift`. The countdown
uses `Text(timerInterval:)`, so the system keeps it running without updates from the app.

---

## App Intents (Siri)

4 shortcuts are registered via `ChronicleShortcuts`:

| Phrase | Intent |
|---|---|
| "Start a focus session in Chronicle" | `StartFocusIntent` |
| "Log a habit in Chronicle" | `LogHabitIntent` |
| "Save a note to Chronicle" | `AddBrainNoteIntent` |
| "Open today's journal in Chronicle" | `OpenTodayJournalIntent` |

To test: Settings → Siri & Search → Chronicle shortcuts.

---

## Insights

`InsightsEngine` (in `AI/InsightsView.swift`) applies simple local rules to reading, habits, focus, mood and
goals. There are no API calls. Its texts must not claim anything the data doesn't show.

---

## Deep Links

| URL | Behavior |
|---|---|
| `chronicle://books` (or any `LibrarySegment` raw value) | Open that module |
| `chronicle://journal/new` | Open today's journal entry |
| `chronicle://focus/start?minutes=25&type=pomodoro` | Start a session |
| `chronicle://timeline`, `insights`, `me` | Open that tab |

Handled in `AppRouter.handle(deepLink:appState:)`. Siri actions leave their link in
`AppRouter.pendingLinkKey`, and RootView opens it once the app is in front.

---

## Common Patterns

### Section header
```swift
Text("My Section").sectionHeader()
// Expands to: .font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary).textCase(.uppercase)
```

### Empty state
```swift
EmptyStateView.books { showSearch = true }
EmptyStateView.entertainment { showAdd = true }
// Or custom:
EmptyStateView(icon: "target", title: "No goals yet",
               message: "...", accentColor: .red,
               actionLabel: "Create Goal", action: { ... })
```

### Shimmer skeleton loading
```swift
RoundedRectangle(cornerRadius: 12)
    .fill(Color(uiColor: .systemGray5))
    .frame(width: 110, height: 160)
    .shimmer()
```

### Timeline event (from any ViewModel)
```swift
let event = TimelineEvent(
    sourceModuleID: "books",
    sourceEntityID: book.id,
    eventType: .bookFinished,
    title: "Finished "\(book.title)""
)
context.insert(event)
try context.save()
```

### AvatarView for SocialUser
```swift
// Use the convenience initializer defined in ChatView.swift:
AvatarView(user: socialUser, size: 44)

// Or the base component:
AvatarView(name: "Alex K.", imageURL: "https://...", size: 44, isOnline: true)
```

---

## Coding Conventions

1. **`@Observable` only** — never `@StateObject` / `@ObservedObject`
2. **`@MainActor`** on all ViewModels
3. **`private var`** for all subviews within a View — use `// MARK: -` to group
4. **`@ViewBuilder`** on computed view properties that use `if`/`switch`
5. **Always `try?`** when saving context in ViewModels unless the caller needs to handle errors
6. **`ChronicleAnimations.impact()`** before every destructive or confirming user action
7. **`prefix(N)`** on all ForEach loops over user data — prevents runaway rendering
8. **No force unwraps (`!`)** — use `guard let` or `?? defaultValue`
9. **Module colors** via `ChronicleColors.{module}` — never hardcode hex in views
10. **Section labels** always `.sectionHeader()` modifier — never manual font styling

---

## Trying it with data

In a debug build, start the app with the environment variable `CHRONICLE_BACKUP=/path/to/backup.json`
to replace everything in the simulator with a backup file.

---

## What's Left

| Feature | Notes |
|---|---|
| iCloud sync | Needs CloudKit-ready models (optional relationships, default values) |
| Accounts and social | Needs a real backend first |
| iPad layout | iPhone only for now |
| Translations | English only for now |
