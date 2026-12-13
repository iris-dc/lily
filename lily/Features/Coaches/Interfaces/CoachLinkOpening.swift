import Foundation

/// Where a link to a coach's page leads, whichever way it reached the app: a universal link, a debug launch's
/// `-open-url`, or a tap on the link in a chat message.
protocol CoachLinkOpening {
    /// Shows the coach's page when `url` is a coach's share link and coaches are in this build, and answers
    /// whether it did; any other URL is left alone.
    @discardableResult
    func receive(_ url: URL) -> Bool
}
