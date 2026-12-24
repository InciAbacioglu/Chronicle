import SwiftUI
import Observation

/// Per-tab navigation path manager.
/// Each tab owns an independent NavigationStack path.
@Observable
final class AppRouter {

    var timelinePath    = NavigationPath()
    var libraryPath     = NavigationPath()
    var socialPath      = NavigationPath()
    var mePath          = NavigationPath()

    // MARK: - Push
    func push(_ route: AppRoute, on tab: AppState.Tab) {
        switch tab {
        case .timeline: timelinePath.append(route)
        case .library:  libraryPath.append(route)
        case .social:   socialPath.append(route)
        case .me:       mePath.append(route)
        default:        break
        }
    }

    // MARK: - Pop
    func pop(on tab: AppState.Tab) {
        switch tab {
        case .timeline: if !timelinePath.isEmpty { timelinePath.removeLast() }
        case .library:  if !libraryPath.isEmpty  { libraryPath.removeLast() }
        case .social:   if !socialPath.isEmpty   { socialPath.removeLast() }
        case .me:       if !mePath.isEmpty       { mePath.removeLast() }
        default:        break
        }
    }

    // MARK: - Pop to root
    func popToRoot(on tab: AppState.Tab) {
        switch tab {
        case .timeline: timelinePath = NavigationPath()
        case .library:  libraryPath  = NavigationPath()
        case .social:   socialPath   = NavigationPath()
        case .me:       mePath       = NavigationPath()
        default:        break
        }
    }

    // MARK: - Deep link handling
    func handle(deepLink url: URL) {
        // chronicle://user/{uid}
        // chronicle://book/{id}
        // chronicle://chat/{conversationID}
        guard url.scheme == "chronicle" else { return }
        let host = url.host ?? ""
        let pathComponents = url.pathComponents.filter { $0 != "/" }

        switch host {
        case "book" where pathComponents.count == 1:
            if let id = UUID(uuidString: pathComponents[0]) {
                push(.bookDetail(id: id), on: .library)
            }
        case "chat" where pathComponents.count == 1:
            push(.chat(conversationID: pathComponents[0]), on: .social)
        case "user" where pathComponents.count == 1:
            push(.friendProfile(uid: pathComponents[0]), on: .social)
        default:
            break
        }
    }
}

// MARK: - Environment Key
private struct AppRouterKey: EnvironmentKey {
    static let defaultValue = AppRouter()
}

extension EnvironmentValues {
    var router: AppRouter {
        get { self[AppRouterKey.self] }
        set { self[AppRouterKey.self] = newValue }
    }
}
