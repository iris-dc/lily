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

    /// Who may do what on this detail, from the tournament on screen (loaded, else the opener's copy), the caller
    /// and where they stand to its chat; `.none` while neither is known.
    var permissions: TournamentPermissions {
        tournament.map {
            TournamentPermissions(tournament: $0,
                                  userID: identity.currentUserID,
                                  now: now(),
                                  chatEnabled: AppConfig.FeatureFlags.chat,
                                  context: destination.context,
                                  room: roomStanding)
        } ?? .none
    }

    /// How many are in, for the People card: the registered entries of the roster where the caller is shown one,
    /// else the root's own count. A guest's detail is the root alone and the opener's copy has no roster yet, so
    /// counting rows there would say nobody entered.
    var enteredCount: Int {
        guard let detail, permissions.showsEntries else { return tournament?.entryCount ?? 0 }
        return detail.registeredEntries.count
    }

    /// What the map's panel offers for this tournament; nothing while it is unknown.
    var panelAction: TournamentPanelAction {
        tournament.map { TournamentPanelAction(tournament: $0, userID: identity.currentUserID, now: now()) } ?? .none
    }

    /// Takes the list's own newer copy of the tournament, for a surface that stays up over the list (the map's
    /// panel); what is loaded under it stays, and the list is not told about a change that came from it.
    func show(_ listed: Tournament) {
        guard listed.id == destination.id else { return }
        switch state {
        case .previewing:
            state = .previewing(listed)
        case .loaded(let detail):
            state = .loaded(TournamentDetail(tournament: listed,
                                             entries: detail.entries,
                                             matches: detail.matches,
                                             standings: detail.standings))
        case .loading, .notFound, .failed:
            break
        }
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
