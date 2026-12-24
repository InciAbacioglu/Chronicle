import XCTest
import SwiftData
@testable import Chronicle

@MainActor
final class ChronicleTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }
    private var profile: UserProfile!

    override func setUp() async throws {
        container = try Persistence.makeContainer(inMemory: true)
        UserDefaults.standard.removeObject(forKey: XPService.lastPerfectDayKey)
        profile = UserProfile(username: "tester", displayName: "Tester")
        context.insert(profile)
        try context.save()
    }

    private func day(_ offset: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: Date.now.startOfDay)!.addingTimeInterval(43_200)
    }

    private func habit(_ frequency: HabitFrequency = .daily, doneOn offsets: [Int]) -> Habit {
        let habit = Habit(name: "Walk", frequency: frequency)
        context.insert(habit)
        for offset in offsets {
            let completion = HabitCompletion(habitID: habit.id)
            completion.completedAt = day(offset)
            habit.completions.append(completion)
        }
        return habit
    }

    // MARK: - Habits

    func testStreakSurvivesUntilTodayIsOver() {
        let h = habit(doneOn: [-3, -2, -1])
        h.recalculateStreak()
        XCTAssertEqual(h.streak, 3)
    }

    func testMissedDayBreaksStreakButKeepsRecord() {
        let h = habit(doneOn: [-6, -5, -4, -3, -1, 0])
        h.recalculateStreak()
        XCTAssertEqual(h.streak, 2)
        XCTAssertEqual(h.longestStreak, 4)
        XCTAssertEqual(h.totalCompletions, 6)
    }

    func testCustomDaysIgnoreDaysOff() {
        // Due only on the weekdays of today and two days ago; yesterday is a day off.
        let h = habit(.custom, doneOn: [-2, 0])
        h.customDays = [0, -2].map { Calendar.current.component(.weekday, from: day($0)) - 1 }
        h.recalculateStreak()
        XCTAssertEqual(h.streak, 2)
        XCTAssertFalse(h.isDue(on: day(-1)))
    }

    func testWeeklyHabitCountsWeeks() {
        let h = habit(.weekly, doneOn: [-14, -7, 0])
        h.recalculateStreak()
        XCTAssertEqual(h.streak, 3)
    }

    func testUndoingAHabitTakesBackXPAndTimeline() throws {
        let vm = HabitsViewModel()
        let h = habit(doneOn: [])
        try context.save()
        vm.load(context: context)
        let before = profile.xp

        try vm.toggleToday(h, context: context)
        XCTAssertTrue(h.isCompletedToday)
        XCTAssertGreaterThan(profile.xp, before)
        XCTAssertEqual(context.timelineEvents(for: h.id).count, 1)

        try vm.toggleToday(h, context: context)
        XCTAssertFalse(h.isCompletedToday)
        XCTAssertEqual(context.timelineEvents(for: h.id).count, 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HabitCompletion>()), 0)
    }

    // MARK: - XP

    func testXPLevelsUpAndDown() {
        let xp = XPService.shared
        let needed = xp.xpRequired(for: 2)
        xp.award(points: needed, to: profile, context: context)
        XCTAssertGreaterThanOrEqual(profile.level, 2)
        xp.revoke(.habitCompleted, from: profile, context: context)
        XCTAssertEqual(profile.xp, needed - XPAward.habitCompleted.points)
        XCTAssertEqual(profile.level, 1)
    }

    func testActiveDaysInARow() {
        let xp = XPService.shared
        xp.registerActiveDay(context: context, now: day(-3))
        xp.registerActiveDay(context: context, now: day(-2))
        xp.registerActiveDay(context: context, now: day(-2))
        XCTAssertEqual(profile.streakDays, 2)
        xp.registerActiveDay(context: context, now: day(0))
        XCTAssertEqual(profile.streakDays, 1)
        XCTAssertEqual(profile.longestStreak, 2)
    }

    // MARK: - Books and media

    func testFinishingABookPaysOnce() throws {
        let vm = BooksViewModel()
        let book = Book(title: "Dune", authors: ["Frank Herbert"], pageCount: 400)
        try vm.save(book, context: context)
        try vm.updateStatus(book, to: .read, context: context)
        XCTAssertEqual(book.currentPage, 400)
        let paid = profile.xp
        try vm.updateStatus(book, to: .reading, context: context)
        XCTAssertNil(book.finishedAt)
        try vm.updateStatus(book, to: .read, context: context)
        XCTAssertEqual(profile.xp, paid)
    }

    func testReadingToTheLastPageFinishesTheBook() throws {
        let book = Book(title: "Dune", authors: [], pageCount: 100)
        try BooksViewModel().save(book, context: context)
        let vm = BookDetailViewModel(book: book)
        vm.openSessionSheet()
        vm.sessionEndPage = "101"
        XCTAssertFalse(vm.isSessionValid)
        vm.sessionEndPage = "100"
        vm.sessionMinutes = "50"
        try vm.logSession(context: context)
        XCTAssertEqual(book.sessions.count, 1)
        XCTAssertEqual(book.readingStatus, .read)
    }

    func testEpisodesAcrossSeasons() throws {
        let vm = EntertainmentViewModel()
        let show = MediaItem(title: "Dark", type: .tvShow)
        try vm.save(show, context: context)
        try vm.logEpisode(for: show, season: 1, episode: 10, context: context)
        try vm.logEpisode(for: show, season: 2, episode: 1, context: context)
        try vm.logEpisode(for: show, season: 2, episode: 1, context: context)
        XCTAssertEqual(show.episodesWatched, 2)
        XCTAssertEqual(show.watchStatus, .watching)
        let next = vm.nextEpisode(for: show)
        XCTAssertEqual(next.season, 2)
        XCTAssertEqual(next.episode, 2)
    }

    // MARK: - Goals and journal

    func testGoalFollowsItsMilestones() throws {
        let vm = GoalsViewModel()
        let goal = Goal(title: "Learn")
        context.insert(goal)
        try vm.addMilestone(title: "One", to: goal, context: context)
        let step = try XCTUnwrap(goal.milestones.first)
        try vm.toggleMilestone(step, goal: goal, context: context)
        XCTAssertEqual(goal.goalStatus, .completed)
        try vm.toggleMilestone(step, goal: goal, context: context)
        XCTAssertEqual(goal.goalStatus, .active)
        XCTAssertNil(goal.completedAt)
    }

    func testEditingAJournalEntryDoesNotPayAgain() throws {
        let vm = JournalViewModel()
        vm.openEditor()
        vm.editorContent = "Hello"
        try vm.saveEntry(context: context)
        let paid = profile.xp
        let entry = try XCTUnwrap(vm.entries.first)
        vm.openEditor(entry: entry)
        vm.editorContent = "Hello again"
        vm.editorIsPrivate = true
        try vm.saveEntry(context: context)
        XCTAssertEqual(profile.xp, paid)
        XCTAssertEqual(vm.entries.count, 1)
        XCTAssertTrue(context.timelineEvents(for: entry.id).allSatisfy(\.isPrivate))
    }

    // MARK: - Focus

    func testFocusFollowsTheClockAndSkipsPauses() {
        let vm = FocusViewModel()
        vm.configure(minutes: 25, type: .pomodoro)
        let start = Date.now
        vm.start(context: context, now: start)
        vm.togglePause(context: context, now: start.addingTimeInterval(600))
        XCTAssertEqual(vm.elapsed, 600)
        vm.togglePause(context: context, now: start.addingTimeInterval(5_000))
        vm.tick(context: context, now: start.addingTimeInterval(5_100))
        XCTAssertEqual(vm.elapsed, 700)
        vm.tick(context: context, now: start.addingTimeInterval(9_000))
        XCTAssertEqual(vm.phase, .completed)
        XCTAssertEqual(vm.sessions.first?.actualDuration, 1_500)
    }

    // MARK: - Data

    func testBackupRoundTrip() throws {
        let book = Book(title: "Dune", authors: ["Frank Herbert"], pageCount: 400)
        try BooksViewModel().save(book, context: context)
        book.notes.append(BookNote(bookID: book.id, content: "Spice"))
        let h = habit(doneOn: [-1, 0])
        let entry = JournalEntry(date: .now, content: "Private words")
        entry.isPrivate = true
        context.insert(entry)
        let goal = Goal(title: "Learn")
        context.insert(goal)
        goal.milestones.append(Milestone(goalID: goal.id, title: "One", order: 0))
        profile.xp = 77
        try context.save()

        let data = try BackupService.make(context: context)
        let other = try Persistence.makeContainer(inMemory: true)
        try BackupService.restore(BackupService.read(data), context: other.mainContext)

        let books = try other.mainContext.fetch(FetchDescriptor<Book>())
        XCTAssertEqual(books.first?.id, book.id)
        XCTAssertEqual(books.first?.notes.first?.content, "Spice")
        let habits = try other.mainContext.fetch(FetchDescriptor<Habit>())
        XCTAssertEqual(habits.first?.id, h.id)
        XCTAssertEqual(habits.first?.streak, 2)
        let journal = try other.mainContext.fetch(FetchDescriptor<JournalEntry>())
        XCTAssertEqual(journal.first?.content, "Private words")
        XCTAssertEqual(journal.first?.isPrivate, true)
        XCTAssertEqual(try other.mainContext.fetch(FetchDescriptor<Goal>()).first?.milestones.count, 1)
        XCTAssertEqual(other.mainContext.userProfile?.xp, 77)
    }

    func testBadBackupIsRefused() {
        XCTAssertThrowsError(try BackupService.read(Data("{}".utf8)))
        XCTAssertThrowsError(try BackupService.read(Data(#"{"app":"Chronicle","version":99}"#.utf8)))
    }

    func testOrphansAreAttachedAgain() throws {
        let book = Book(title: "Old", authors: [])
        context.insert(book)
        context.insert(ReadingSession(bookID: book.id, startPage: 0, endPage: 10))
        try context.save()
        XCTAssertEqual(book.sessions.count, 0)
        Persistence.repairOrphans(context: context)
        XCTAssertEqual(book.sessions.count, 1)
    }

    func testEraseAll() throws {
        try BooksViewModel().save(Book(title: "Dune", authors: []), context: context)
        try Persistence.eraseAll(context: context)
        XCTAssertNil(context.userProfile)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Book>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<TimelineEvent>()), 0)
    }

    // MARK: - Search results

    func testFilmsAreFilteredFromWikipedia() {
        func page(_ id: Int, _ title: String, _ about: String) -> OpenMediaService.WikiResponse.Page {
            .init(pageid: id, title: title, index: id, description: about, extract: nil)
        }
        let movies = OpenMediaService.movies(from: [
            page(2, "Inception (soundtrack)", "2010 film score by Hans Zimmer"),
            page(1, "Inception (2010 film)", "2010 film by Christopher Nolan"),
            page(3, "Christopher Nolan", "British and American filmmaker"),
        ])
        XCTAssertEqual(movies.map(\.title), ["Inception"])
        XCTAssertNil(movies.first?.toMediaItem().tmdbID)
    }

    func testOpenLibraryBook() {
        let item = OpenLibraryService.item(
            from: .init(key: "/works/OL1W", title: "Dune", authorName: ["Frank Herbert"], coverI: 5,
                        numberOfPagesMedian: 604, firstPublishYear: 1965), isbn: nil)
        let book = item.toBook()
        XCTAssertEqual(book.openLibraryID, "/works/OL1W")
        XCTAssertNil(book.googleBooksID)
        XCTAssertEqual(book.pageCount, 604)
        XCTAssertEqual(book.coverURL, "https://covers.openlibrary.org/b/id/5-M.jpg")
    }

    func testFocusLink() {
        let state = AppState()
        AppRouter().handle(deepLink: URL(string: "chronicle://focus/start?minutes=50&type=deepWork")!, appState: state)
        XCTAssertEqual(state.focusRequest?.minutes, 50)
        XCTAssertEqual(state.librarySegment, .focus)
    }
}
