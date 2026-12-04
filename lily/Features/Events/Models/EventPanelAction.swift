import Foundation

/// What the map panel's main control offers for the event it shows. The detail's own rules (`Participation`) with
/// one more: a guest looking at a game they could join is offered the join, which leads to sign-in.
nonisolated enum EventPanelAction: Equatable {
    case join, signIn, leave, full, hosting
    /// Nothing to offer: the game has started, or a guest is looking at a full one.
    case none

    /// The control as it is drawn: a guest's join and a member's look the same, so signing in swaps nothing.
    var drawn: EventPanelAction { self == .signIn ? .join : self }

    init(event: SportEvent, userID: String?, now: Date = .now) {
        switch Participation(event: event, userID: userID, now: now) {
        case .join: self = .join
        case .leave: self = .leave
        case .full: self = .full
        case .hosting: self = .hosting
        case .hidden: self = userID == nil && event.startsAt > now && !event.isFull ? .signIn : .none
        }
    }
}
