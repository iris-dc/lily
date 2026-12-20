import SwiftUI

/// Who asked for a screen and what they were looking at as they asked: taken before a wait whose answer opens a
/// screen, and held against what stands once it answers.
struct StandingPlace: Equatable {
    /// The caller; `nil` for a guest.
    let userID: String?
    /// The shell the caller stood in. A session that ended since took its screens along, also for the same
    /// person signing in again.
    let shell: Int
    let tab: AppTab
    /// That tab's stack as it stood.
    let path: NavigationPath
    /// The pane the Coaches root showed, where the caller stood on the Coaches tab; `nil` on any other, where
    /// that pane is nothing they look at.
    let pane: CoachesSegment?
    /// Whether the profile sheet, or the Premium offer's cover, stood over the tabs.
    let isUnderProfile: Bool
}

/// The one check around a wait whose answer opens a screen. The answer belongs to whoever asked, where they
/// asked: shown to the next person who signs in it gives away a conversation or a session, and pushed over what
/// the caller moved on to it takes them where they did not ask to go. So the place is taken before the wait, and
/// the answer is dropped unless it still stands.
protocol PlaceKeeping {
    /// The caller and what they look at now.
    func stand() -> StandingPlace
    /// Whether the caller who stood at `place` is still in the session they asked in: all that a landing asks,
    /// which takes the caller from wherever they are. `what` names the answer in the line that says it was
    /// dropped.
    func isStillCaller(at place: StandingPlace, orDrop what: String) -> Bool
    /// Whether that caller also still looks at what they asked from: the same tab and stack, the same pane of
    /// the Coaches root, the profile sheet up or down as it was.
    func stillStands(_ place: StandingPlace, orDrop what: String) -> Bool
}
