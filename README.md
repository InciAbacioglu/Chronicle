# Chronicle

A personal "life OS" for iPhone: books, films and series, journal, habits, goals, focus sessions and notes in one SwiftUI app, joined by a single timeline and a light XP system.

No account, no server, no tracking. Everything you write stays on the phone.

![Timeline, books, habits and insights](docs/screens.png)

## What it does

- **Seven modules:** books, entertainment, journal, habits, goals, focus and a "second brain" for notes. Turn off the ones you don't use.
- **Quick capture:** one + button to add to any module.
- **Timeline:** everything you log lands on one timeline you can filter by module and period. Private journal entries stay off it unless you choose otherwise.
- **Search without API keys:** books from Open Library (with a barcode scanner), series from TVmaze, films from Wikipedia, anime from AniList. You can also add anything by hand.
- **Habits** that are daily, weekly or on chosen days, with streaks that respect days off, reminders and undo.
- **Focus timer** that keeps time in the background, with a Live Activity and a notification at the end.
- **Widgets** for your streak, current book, focus sessions and today's timeline.
- **Siri and Shortcuts:** start a focus session, log a habit, save a note, open today's journal.
- **XP, levels, achievements and daily quests,** plus charts and a yearly review, all worked out on the device.
- **Face ID lock,** and a full backup to one JSON file that you can restore on another phone.

## Limits

- There is no sync. Move to a new phone with **Settings → Back Up My Data**.
- Films found through Wikipedia have no poster. A free TMDB key adds posters, cast and trending lists.
- Accounts, friends and chat exist in the code only as a prototype with sample data. They are switched off in `Core/Features.swift`.

## Run it

You need Xcode with an iOS 17+ simulator, and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
xcodegen generate
open Chronicle.xcodeproj
```

Choose the `Chronicle` scheme and an iPhone simulator, then run. Press ⌘U for the unit tests.

**Optional keys:** set `TMDB_API_KEY` or `GOOGLE_BOOKS_KEY` as environment variables in the Xcode scheme. Never put them in the source.

**On your own iPhone:** choose your team under *Signing & Capabilities* for both the `Chronicle` and `ChronicleWidgets` targets. If the bundle ID is taken, change `APP_ID` and the App Group name as described at the top of `project.yml`.

## Structure

SwiftUI, SwiftData and `@Observable` view models (MVVM). Each feature lives in `Modules/`, with shared parts in `Design/`, `Components/` and `Services/`. The project file is generated from `project.yml`. See [CLAUDE.md](CLAUDE.md) for the developer guide and [PRIVACY.md](PRIVACY.md) for the privacy policy.
