import Foundation

/// What Find shows under its search field: the cards whenever any coach passes the search and the filter, the
/// spinner before the first answer (and while the answer for a newly chosen sport is out with nothing to show
/// meanwhile), else why there is none.
nonisolated enum CoachFindState: Equatable, Sendable {
    case loading
    case failed
    /// The backend listed nobody, and nothing narrows the list.
    case empty
    /// The search or the filter hides every coach; the screen offers to lift both.
    case nothingMatches
    case list

    /// `isWaiting` is the first load, or the answer for a newly chosen sport being out. A failed load is shown only
    /// while nothing is listed for the sport: coaches the filter hides are still content, so the way out is the
    /// filter's.
    static func resolve(isWaiting: Bool,
                        loadFailed: Bool,
                        hasCoaches: Bool,
                        hasVisibleCoaches: Bool,
                        isNarrowed: Bool) -> CoachFindState {
        if hasVisibleCoaches { return .list }
        if isWaiting { return .loading }
        if !hasCoaches, loadFailed { return .failed }
        return isNarrowed ? .nothingMatches : .empty
    }
}
