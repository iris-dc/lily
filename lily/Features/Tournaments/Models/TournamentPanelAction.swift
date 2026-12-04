import Foundation

/// What the map panel's main control offers for the tournament it shows. The detail's own rules
/// (`TournamentParticipation`) folded for a panel with no sheets of its own: an individual joins in one tap, a
/// team's captain is sent to the tournament's page for the team's name, and a guest who could enter is offered the
/// join, which leads to sign-in. Leaving is the page's, where the confirmation lives.
nonisolated enum TournamentPanelAction: Equatable {
    case join, signIn, team, entered, full, closed
    /// Nothing to offer: a guest looking at a tournament that is full or no longer takes entries.
    case none

    /// The control as it is drawn: a guest's join and an entrant-to-be's look the same, so signing in swaps nothing.
    var drawn: TournamentPanelAction { self == .signIn ? .join : self }

    init(tournament: Tournament, userID: String?, now: Date = .now) {
        switch TournamentParticipation(tournament: tournament, userID: userID, now: now) {
        case .join: self = .join
        case .createTeam: self = .team
        case .leave, .entered: self = .entered
        case .full: self = .full
        case .registrationClosed: self = .closed
        case .hidden:
            let couldEnter = tournament.isRegistrationOpen(now: now) && !tournament.isFull
            self = userID == nil && couldEnter ? .signIn : .none
        }
    }
}
