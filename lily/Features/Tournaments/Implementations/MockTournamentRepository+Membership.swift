import Foundation

#if DEBUG
/// A private tournament hosted in a group follows the group, as on the backend: who it is there for, and what the
/// caller's leave of a private group does to that group's tournaments.
extension MockTournamentRepository {
    /// Whether the tournament is there for the caller. A public one is for everybody. A private one that stands
    /// alone, or whose group is gone, is there for the people it names (its organiser, its players, the invited).
    /// A private one hosted in a group is there for the group's members and for a guest an invite names: having
    /// entered it, or organising it, is no grant once the group is left.
    func isThere(_ tournament: Tournament) -> Bool {
        if tournament.isPublic { return true }
        guard identity.currentUserID != nil else { return false }
        let isInvited = invitedTournamentIDs.contains(tournament.id)
        guard let group = tournament.group.flatMap({ groups.find($0.id) }), !group.isDeleted else {
            return isOrganizerOrPlayer(tournament) || isInvited
        }
        return group.isMember || isInvited
    }

    /// Somebody a private group banned is invited into none of its private tournaments.
    func isBannedByHostingGroup(_ userID: String, of tournament: Tournament) -> Bool {
        guard !tournament.isPublic, let groupID = tournament.group?.id else { return false }
        return groups.roster(of: groupID).contains { $0.userId == userID && $0.role == .banned }
    }

    /// The caller left a private group, as the backend's departure pass settles that group's tournaments: an open
    /// one they organise is cancelled, their entry in one still in registration is withdrawn, an entry in one that
    /// started stays as history, and no tournament of the group names them as invited any more. The room of a
    /// private one closes to them either way.
    func withdrawFromTournaments(ofGroup groupID: String) {
        let caller = MockTournamentFixtures.callerMarker
        for detail in details.values where detail.tournament.group?.id == groupID {
            let tournament = detail.tournament
            invitedTournamentIDs.remove(tournament.id)
            if tournament.isOrganized(by: caller), Self.isOpen(tournament) {
                store(detail.replacing(tournament: tournament.cancelling(at: now())))
                logger.info(.tournaments, "Mock tournament \(tournament.id) cancelled: its organiser left group \(groupID)")
            } else if tournament.status == .registration, detail.entry(containing: caller) != nil {
                withdrawCaller(from: detail, logging: "Mock tournament \(tournament.id): the caller left group \(groupID)")
            }
            if !tournament.isPublic { groups.shutRoom(id: tournament.id) }
        }
    }
}
#endif
