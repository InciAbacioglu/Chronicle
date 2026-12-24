# Chronicle — Developer Guide

> Personal Life Operating System for iPhone. Track books, entertainment, journal, habits, goals, focus, and your second brain — all in one premium SwiftUI app with a social layer.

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

# 4. Set your API keys (never commit these)
cp APIKeys.example.swift Chronicle/Services/Networking/APIKeys.swift
# Edit APIKeys.swift with real values

# 5. Run on iPhone 17+ simulator (iOS 17.0 minimum)
```

---

## Architecture

```
Chronicle/
├── App/                    # @main entry, ModelContainer setup
├── Core/
│   ├── AppState.swift      # @Observable global state (tabs, theme, accent)
│   ├── DI/                 # DependencyContainer — protocol-based DI
│   ├── ModuleRegistry/     # ChronicleModule protocol + registration
│   └── Router/             # AppRouter, AppRoute enum, deep links
├── Models/
│   ├── Enums/AllEnums.swift
│   └── Local/              # All SwiftData @Model classes
├── Modules/                # Feature modules (each is self-contained)
│   ├── Books/
│   ├── Entertainment/
│   ├── Focus/
│   ├── Goals/
│   ├── Habits/
│   ├── Journal/
│   ├── SecondBrain/
│   ├── Social/
│   └── Timeline/
├── Services/
│   ├── Networking/         # API clients (TMDB, Google Books, AniList)
│   ├── Repositories/       # SwiftData repository protocol + impls
│   └── Gamification/       # XPService — XP awards + achievement checks
├── AI/                     # InsightsEngine + InsightsView (local pattern analysis)
├── Views/
│   ├── Analytics/          # AnalyticsDashboardView (Swift Charts)
│   ├── Capture/            # CaptureSheetView (FAB sheet)
│   ├── Library/            # LibraryView (7-segment unified library)
│   ├── Navigation/         # RootView, CustomTabBar
│   ├── Profile/            # MeView, SettingsView
│   └── Social/             # SocialView (feed/messages/friends)
├── Widgets/                # WidgetKit — SEPARATE Xcode target
├── LiveActivities/         # ActivityKit — Focus Live Activity
├── AppIntents/             # Siri + Spotlight integration
├── Design/                 # ChronicleColors, Spacing, Typography, Animations
├── Components/             # Reusable UI (cards, buttons, charts, avatars)
├── Extensions/             # Swift + SwiftUI extensions
└── Authentication/         # Auth flow, biometric lock, onboarding
```

### Pattern: MVVM + Repository

```
View → ViewModel (@Observable) → Repository Protocol → SwiftData / API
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

### Registering a new module

1. Create the module directory structure above
2. Add a `final class SomeModule: ChronicleModule` in `ModuleStubs.swift`
3. Call `registry.register(SomeModule())` in `ModuleRegistry.registerDefaults()`
4. Add a segment to `LibraryView.LibrarySegment`
5. Add the model to `ModelContainer` in `ChronicleApp.swift`

---

## API Keys

Keys are loaded from environment variables (never hardcoded):

```swift
// APIConfiguration.swift
static var tmdbAPIKey: String { ProcessInfo.processInfo.environment["TMDB_API_KEY"] ?? "" }
```

**Local development**: Copy `APIKeys.example.swift` → `APIKeys.swift` (gitignored), or set in Xcode scheme's Environment Variables.

**Never commit**: `GoogleService-Info.plist`, `APIKeys.swift`

| Service | Key Name | Where |
|---|---|---|
| TMDB | `TMDB_API_KEY` | Scheme env / APIKeys.swift |
| AniList | No key needed | GraphQL, public |
| Google Books | `GOOGLE_BOOKS_KEY` | Scheme env / APIKeys.swift |
| Firebase | `GoogleService-Info.plist` | Add to project, gitignored |

---

## External Services

### TMDB (movies + TV)
```swift
TMDBService.shared.searchMovies(query:)     // → [TMDBMovie]
TMDBService.shared.searchTV(query:)         // → [TMDBTVShow]
TMDBService.shared.trendingMovies()         // → [TMDBMovie]
TMDBService.shared.movieDetail(id:)         // → TMDBMovieDetail (with credits)
```

### AniList (anime, via GraphQL)
```swift
AniListService.shared.searchAnime(query:)   // → [AniListMedia]
AniListService.shared.searchManga(query:)   // → [AniListMedia]
```

### Google Books
```swift
GoogleBooksService.shared.search(query:)    // → [GoogleBookItem]
GoogleBooksService.shared.fetchByISBN(_:)   // → GoogleBookItem?
```

---

## Gamification

XP is awarded via `XPService.shared`:

```swift
// In a ViewModel, after a successful action:
if let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first {
    XPService.shared.award(.bookFinished, to: profile, context: context)
    XPService.shared.checkBooksAchievements(readCount: vm.readCount, profile: profile, context: context)
}
```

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

## Social System (Firebase)

The social layer uses Firebase. All personal data stays in SwiftData/CloudKit. Firebase handles only:
- User discovery (Firestore: `users/{uid}`)
- Friend relationships (Firestore: `users/{uid}/friends`)
- Chat messages (Realtime Database: `chats/{conversationID}/messages`)
- Online presence (Realtime Database: `presence/{uid}`)

**Current status**: Firebase SDK is not yet linked. `FirebaseAuthService` throws stubs. Use `MockAuthService` for development.

To enable Firebase:
1. Create project at console.firebase.google.com
2. Download `GoogleService-Info.plist` → drag into Xcode (do NOT commit)
3. Uncomment Firebase SPM dependencies in `project.yml`
4. Run `xcodegen generate`
5. Replace stub implementations in `FriendsViewModel` + `ChatViewModel`

---

## Widgets (Separate Target)

`ChronicleWidgets.swift` belongs to the **ChronicleWidgets** Xcode extension target — NOT the main app.

Available widgets:
- `HabitStreakWidget` — small/medium, shows top streak
- `ReadingProgressWidget` — medium, current book progress
- `FocusTimerWidget` — small, today's session count
- `TimelineTodayWidget` — medium/large, today's logged events

To enable widget data sharing: set up an **App Group** (`group.com.chronicle.app`) in both the main app and widget target entitlements, then replace `// TODO: App Group` comments with real `ModelContainer(configurations: .init(groupContainer: .identifier("group.com.chronicle.app")))`.

---

## Live Activities

`FocusLiveActivity.swift` powers the Dynamic Island during Focus sessions.

To enable:
1. Add `NSSupportsLiveActivities: YES` to `Info.plist`
2. Add `NSSupportsLiveActivitiesFrequentUpdates: YES` (optional, for <15s updates)
3. Request ActivityKit entitlement in your Apple Developer account

`FocusActivityManager.shared` is already wired into `FocusViewModel` — it auto-starts on session begin and ends on completion or stop.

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

## AI Insights

`InsightsEngine` (in `AI/InsightsView.swift`) is a **local, pattern-based** analysis engine — no API calls. It generates up to 8 contextual insights by analyzing:

- Reading pace and consistency
- Habit streak risk (habits not completed by 6pm)
- Focus hours vs. weekly goal
- Mood trends from journal entries
- Goal momentum and overdue alerts
- Second Brain capture velocity
- Binge-watching patterns

**Future**: Replace with Claude API calls for natural-language summaries. The `InsightsEngine.generate()` function signature is designed to be swappable.

---

## Deep Links

Format: `chronicle://module/action`

| URL | Behavior |
|---|---|
| `chronicle://books` | Open Books tab |
| `chronicle://journal/new` | Open journal editor |
| `chronicle://focus/start` | Open Focus tab |
| `chronicle://add/me` | Open friend discovery |

Handled in `AppRouter.handle(deepLink:)` via `.onOpenURL` in `RootView`.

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

## File Count Summary

| Phase | Files | Status |
|---|---|---|
| Phase 1 — Foundation | 28 files | ✅ Complete |
| Phase 2 — Core Modules | 22 files | ✅ Complete |
| Phase 3 — Polish + Social | 21 files | ✅ Complete |
| **Total** | **~84 Swift files** | **✅ App is buildable** |

---

## What's Left (Future Phases)

| Feature | Notes |
|---|---|
| Firebase SDK integration | Link SDK, replace stubs in `FriendsViewModel`, `ChatViewModel` |
| CloudKit sync | Enable in entitlements, test multi-device |
| App Group for widgets | Share SwiftData container with widget extension |
| Push notifications | FCM for social, local for habit reminders |
| VisionKit barcode scan | ISBN scanner in `BookSearchView` |
| Core ML | On-device mood prediction from journal text |
| Game Center leaderboards | Weekly XP rankings |
| Life Wrapped | Annual review screen (similar to Spotify Wrapped) |
| iPad / macOS Catalyst | Expand beyond iPhone |
| Haptic patterns | Custom CoreHaptics engine for level-up |
