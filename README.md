# Chronicle

A personal "life OS" for iPhone: books, films and series, journal, habits, goals, focus sessions and notes in one SwiftUI app, joined by a single timeline and a light XP system.

![Capture sheet, book library and profile](docs/screens.png)

## What works

- **Seven modules** – books, entertainment, journal, habits, goals, focus and a "second brain" for notes, all stored on the device with SwiftData
- **Quick capture** – one + button to add to any module
- **Timeline** – everything you log lands on one filterable timeline
- **XP, levels, achievements and daily quests**
- **Insights and charts** – computed on the device, with no external AI service
- **Search** – books through Google Books, films and series through TMDB, anime through AniList
- **Siri shortcuts, a focus Live Activity and Face ID lock** are in the code

## What doesn't yet

- **Accounts are a stub.** Sign-in accepts anything; no Firebase SDK is linked.
- **Friends and chat show sample data.**
- **Widgets, and the Siri habit and note actions, can't read or save app data** until an App Group is set up.
- There are no automated tests.

## Run it

You need Xcode with an iOS 17+ simulator, and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
xcodegen generate
open Chronicle.xcodeproj
```

Choose the `Chronicle` scheme and an iPhone simulator, then run. On the sign-in screen, any email and password will do.

Film and series search needs a TMDB key, and book search needs a Google Books key. Set `TMDB_API_KEY` and `GOOGLE_BOOKS_KEY` as environment variables in the Xcode scheme; never put them in the source.

## Structure

SwiftUI, SwiftData and `@Observable` view models (MVVM). Each feature lives in `Modules/`, with shared parts in `Design/`, `Components/` and `Services/`. The project file is generated from `project.yml`. See [CLAUDE.md](CLAUDE.md) for the detailed developer guide.
