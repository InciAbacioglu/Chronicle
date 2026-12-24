import Foundation

/// Parts of the app that need a server Chronicle doesn't have yet.
/// The code stays in the project, but nobody sees sample people or a sign-in that checks nothing.
enum Features {
    /// Sign-in and accounts. Needs a real `AuthServiceProtocol` implementation.
    static let accounts = false
    /// Friends, chat and the feed. Needs a backend; the view models still return sample data.
    static let social = false
}
