import Foundation

/// Who the caller is to the tournament on screen and what that allows: read from the loaded tournament, else the
/// opener's copy, and the signed-in caller. In an extension so the view model's main file keeps the loading alone.
extension TournamentDetailViewModel {
    var role: TournamentRole {
        tournament.map { TournamentRole(tournament: $0, userID: identity.currentUserID) } ?? .guest
    }

    var participation: TournamentParticipation {
        tournament.map { TournamentParticipation(tournament: $0, userID: identity.currentUserID, now: now()) } ?? .hidden
    }

    /// Who may do what on this detail, from the tournament on screen (loaded, else the opener's copy) and the caller;
    /// `.none` while neither is known.
    var permissions: TournamentPermissions {
        tournament.map {
            TournamentPermissions(tournament: $0,
                                  userID: identity.currentUserID,
                                  now: now(),
                                  chatEnabled: AppConfig.FeatureFlags.chat,
                                  context: destination.context)
        } ?? .none
    }

    var reportTarget: ReportTarget { .tournament(id: destination.id) }

    /// The winning entry's name once the tournament is completed; `nil` before and when the entry is unknown.
    var winnerName: String? {
        guard let detail, detail.tournament.status == .completed else { return nil }
        return detail.tournament.winnerEntryId.flatMap(detail.entry(id:))?.name
    }

    func isSelf(_ userID: String) -> Bool {
        userID == identity.currentUserID
    }
}
