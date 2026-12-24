import Foundation

/// The few facts the widgets show. The app writes them, the widgets only read them,
/// so the two never open the database at the same time.
struct WidgetSnapshot: Codable, Equatable {

    struct HabitInfo: Codable, Equatable {
        var name: String
        var streak: Int
        var lastCompleted: Date?
        var colorHex: String
    }
    struct BookInfo: Codable, Equatable {
        var title: String
        var author: String
        var currentPage: Int
        var totalPages: Int?
    }
    struct EventInfo: Codable, Equatable {
        var date: Date
        var icon: String
        var title: String
        var moduleID: String
    }

    var habit: HabitInfo?
    var book: BookInfo?
    var focusDates: [Date] = []
    var events: [EventInfo] = []

    // MARK: - Storage
    static let appGroup = "group.com.inciabacioglu.chronicle"
    private static let key = "chronicle.widgetSnapshot"

    static func load() -> WidgetSnapshot {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: key),
              let value = try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
        else { return WidgetSnapshot() }
        return value
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: Self.appGroup)?.set(data, forKey: Self.key)
    }

    // MARK: - What is true on a given day
    func habitDone(on day: Date) -> Bool {
        guard let last = habit?.lastCompleted else { return false }
        return Calendar.current.isDate(last, inSameDayAs: day)
    }
    func focusCount(on day: Date) -> Int {
        focusDates.filter { Calendar.current.isDate($0, inSameDayAs: day) }.count
    }
    func events(on day: Date) -> [EventInfo] {
        events.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }
    }
}
