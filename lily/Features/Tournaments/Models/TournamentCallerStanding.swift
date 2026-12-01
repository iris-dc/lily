/// What the caller is to a tournament, for the header's chip: its organiser whatever its state, a player while it
/// runs, or an outsider told that entries closed. Nothing for a guest, for someone who can still enter, and once
/// the tournament is over for anyone but the organiser: the header's outcome line speaks then.
nonisolated enum TournamentCallerStanding: Equatable, Sendable {
    case organizing
    case entered
    case registrationClosed

    init?(tournament: Tournament, role: TournamentRole, participation: TournamentParticipation) {
        if role.isOrganizer {
            self = .organizing
        } else if tournament.status.isOver {
            return nil
        } else if tournament.hasEntered {
            self = .entered
        } else if participation == .registrationClosed {
            self = .registrationClosed
        } else {
            return nil
        }
    }
}
