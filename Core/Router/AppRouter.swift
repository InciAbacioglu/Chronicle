import SwiftUI
import Observation

/// Turns `chronicle://` links from widgets, Siri and notifications into a place in the app.
@Observable
@MainActor
final class AppRouter {

    /// Siri actions run before any screen exists, so they leave the link here for RootView.
    static let pendingLinkKey = "chronicle.pendingLink"

    func handle(deepLink url: URL, appState: AppState) {
        guard url.scheme == "chronicle" else { return }
        let action = url.pathComponents.first { $0 != "/" }

        switch url.host() ?? "" {
        case "timeline": appState.selectedTab = .timeline
        case "insights": appState.selectedTab = .insights
        case "me":       appState.selectedTab = .me
        case let module:
            guard let segment = LibrarySegment(rawValue: module) else { return }
            appState.openLibrary(segment)
            if segment == .journal, action == "new" { appState.journalEditorRequested = true }
            if segment == .focus, action == "start" {
                let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
                let minutes = query.first { $0.name == "minutes" }?.value.flatMap(Int.init)
                let type = query.first { $0.name == "type" }?.value.flatMap(FocusType.init(rawValue:))
                appState.focusRequest = FocusRequest(
                    minutes: min(max(minutes ?? 25, 1), 240), type: type ?? .pomodoro)
            }
        }
    }

    func consumePendingLink(appState: AppState) {
        guard let raw = UserDefaults.standard.string(forKey: Self.pendingLinkKey),
              let url = URL(string: raw) else { return }
        UserDefaults.standard.removeObject(forKey: Self.pendingLinkKey)
        handle(deepLink: url, appState: appState)
    }
}

struct FocusRequest: Equatable {
    let id = UUID()
    let minutes: Int
    let type: FocusType
}

/// The modules shown in the Library tab. Raw values match the module IDs.
enum LibrarySegment: String, CaseIterable, Identifiable {
    case books, entertainment, journal, habits, goals, focus, brain

    var id: String { rawValue }
    var label: String { rawValue.capitalized }

    var icon: String {
        switch self {
        case .books:         return "book.fill"
        case .entertainment: return "film.fill"
        case .journal:       return "pencil.and.outline"
        case .habits:        return "flame.fill"
        case .goals:         return "target"
        case .focus:         return "timer"
        case .brain:         return "lightbulb.fill"
        }
    }
    var color: Color { ChronicleColors.module(for: rawValue) }
}
