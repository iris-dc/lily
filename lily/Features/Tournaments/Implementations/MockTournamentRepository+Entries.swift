import Foundation

#if DEBUG
/// Entering and leaving: the rules of the backend's entry transactions, in memory, with the refusals read in the order
/// the backend reads them (the entry's before the root's, who may act before the registration window). Every write that
/// puts a player in or takes them out moves the room's roster in the group mock the same way.
extension MockTournamentRepository {
    /// The organiser's removal is answered first, then a team's name is judged, as the backend reads the body
    /// before counting the caller's rooms; then the caller's cap and the root's conditions.
    func join(id: String, teamName: String?) async throws -> TournamentEntry {
        try requireCaller()
        let detail = try readable(id)
        try requireNotRemoved(from: id, as: .byOrganizer)
        let tournament = detail.tournament
        let name = teamName?.asName ?? ""
        if tournament.isTeam, TeamNameIssue.issue(in: name) != nil { throw AppError.tournamentActionFailed }
        try requireRoomSlot(detail)
        try requireEnterable(detail)
        guard !tournament.isFull else { throw AppError.tournamentFull }
        let caller = MockTournamentFixtures.callerMarker
        let member = EntryMember(userId: caller, displayName: AppBranding.Tournaments.Create.mockOrganizerName)
        entrySequence += 1
        let entry = TournamentEntry(id: nextEntryID(in: id),
                                    tournamentId: id,
                                    name: tournament.isTeam ? name : member.displayName,
                                    captainUserId: caller,
                                    members: [member],
                                    seed: detail.entries.count + 1,
                                    createdAt: now())
        let updated = counting(detail.replacing(entries: detail.entries + [entry]), entries: tournament.entryCount + 1)
        enter(updated, logging: "Tournament \(id) joined as entry \(entry.id)")
        return entry.replacingUser(caller, with: identity.currentUserID)
    }

    /// The organiser's removal is answered before anything is read for the team, then the caller's cap, the
    /// team's refusals (gone, the caller in it, taken out of it by its captain, full) and the tournament's
    /// (registration over, the caller in another entry), as the backend's transaction reads them.
    func joinTeam(id: String, entryID: String) async throws -> TournamentEntry {
        try requireCaller()
        let detail = try readable(id)
        // A team's route answers the organiser's removal under the same words as its captain's.
        try requireNotRemoved(from: id, as: .fromTeam)
        try requireRoomSlot(detail)
        guard let index = detail.entries.firstIndex(where: { $0.id == entryID }) else { throw AppError.entryNotFound }
        let caller = MockTournamentFixtures.callerMarker
        guard !detail.entries[index].contains(userID: caller) else { throw AppError.alreadyEntered }
        guard removedFromEntry[entryID]?.contains(caller) != true else { throw AppError.tournamentRemoval(.fromTeam) }
        guard !detail.entries[index].isFull(teamSize: detail.tournament.teamSize) else { throw AppError.teamFull }
        try requireEnterable(detail)
        let member = EntryMember(userId: caller, displayName: AppBranding.Tournaments.Create.mockOrganizerName)
        var entries = detail.entries
        entries[index] = entries[index].adding(member)
        let updated = counting(detail.replacing(entries: entries), entries: detail.tournament.entryCount)
        enter(updated, logging: "Tournament \(id) joined team \(entryID)")
        return entries[index].replacingUser(caller, with: identity.currentUserID)
    }

    /// The captain or the organiser adds a player by name: the name is judged first (the body's validation), then who
    /// may act, then whether the team holds the add's own id already (answered as it stands, also when it is full by
    /// now), then the team's room and the window, as the backend's transaction reads them. No room moves: a
    /// hand-added player has no account.
    func addMember(id: String, entryID: String, name: String, clientMemberID: String) async throws -> TournamentEntry {
        try requireCaller()
        let detail = try readable(id)
        if TeamNameIssue.issue(in: name) != nil { throw AppError.tournamentActionFailed }
        guard let index = detail.entries.firstIndex(where: { $0.id == entryID }) else { throw AppError.entryNotFound }
        let entry = detail.entries[index]
        try requireManages(entry, in: detail)
        let member = EntryMember(userId: EntryMember.manualID(forClientMemberID: clientMemberID),
                                 displayName: name.asName,
                                 manual: true)
        guard !entry.contains(userID: member.userId) else {
            logger.info(.tournaments, "Tournament \(id): \(member.userId) was in entry \(entryID) already; nobody added")
            return entry.replacingUser(MockTournamentFixtures.callerMarker, with: identity.currentUserID)
        }
        guard !entry.isFull(teamSize: detail.tournament.teamSize) else { throw AppError.teamFull }
        guard detail.tournament.isRegistrationOpen(now: now()) else { throw AppError.registrationClosed }
        var entries = detail.entries
        entries[index] = entries[index].adding(member)
        store(counting(detail.replacing(entries: entries), entries: detail.tournament.entryCount))
        logger.info(.tournaments, "Tournament \(id): added \(member.userId) to entry \(entryID) by hand")
        return entries[index].replacingUser(MockTournamentFixtures.callerMarker, with: identity.currentUserID)
    }

    /// The captain of the entry or the organiser; the backend's FORBIDDEN for anyone else, as the remote
    /// repository restates it on a team's routes.
    private func requireManages(_ entry: TournamentEntry, in detail: TournamentDetail) throws {
        let caller = MockTournamentFixtures.callerMarker
        guard entry.isCaptain(caller) || detail.tournament.isOrganized(by: caller) else {
            throw AppError.tournamentRemoval(.notTheirTeam)
        }
    }

    /// The player themselves, their captain or the organiser, judged before the registration window as the backend
    /// judges it; an emptied entry is deleted and the count drops.
    func leave(id: String, entryID: String, userID: String) async throws -> TournamentEntry? {
        try requireCaller()
        let detail = try readable(id)
        guard let index = detail.entries.firstIndex(where: { $0.id == entryID }) else { throw AppError.entryNotFound }
        let entry = detail.entries[index]
        let caller = MockTournamentFixtures.callerMarker
        let target = userID == identity.currentUserID ? caller : userID
        if target != caller { try requireManages(entry, in: detail) }
        guard detail.tournament.status == .registration else { throw AppError.registrationClosed }
        guard let leaver = entry.members.first(where: { $0.userId == target }) else { throw AppError.entryNotFound }
        if target != caller, !leaver.isManual { noteRemoval(of: [target], from: detail, entryID: entryID) }
        let verb = target == caller ? "left" : "removed \(userID) from"
        let remaining = take(target, outOfEntryAt: index, in: detail, logging: "Tournament \(id): \(verb) entry \(entryID)")
        return remaining?.replacingUser(caller, with: identity.currentUserID)
    }

    /// The caller's entry given up outside the entry routes (the departure pass after a private group was left):
    /// their place goes, an emptied entry with it, and their row in the room.
    func withdrawCaller(from detail: TournamentDetail, logging message: String) {
        let caller = MockTournamentFixtures.callerMarker
        guard let index = detail.entries.firstIndex(where: { $0.contains(userID: caller) }) else { return }
        take(caller, outOfEntryAt: index, in: detail, logging: message)
    }

    /// One player out of one entry: an emptied entry is deleted and the count drops; answers what is left of it.
    @discardableResult
    private func take(_ target: String,
                      outOfEntryAt index: Int,
                      in detail: TournamentDetail,
                      logging message: String) -> TournamentEntry? {
        var entries = detail.entries
        // A hand-added player has no room row: nobody departs and the epoch stays.
        let leavesRoom = !(entries[index].members.first { $0.userId == target }?.isManual ?? true)
        let remaining = entries[index].removing(userID: target)
        if let remaining { entries[index] = remaining } else { entries.remove(at: index) }
        let count = detail.tournament.entryCount - (remaining == nil ? 1 : 0)
        let updated = counting(detail.replacing(entries: entries),
                               entries: count,
                               departed: leavesRoom && target != detail.tournament.organizerUserId)
        depart(updated, userIDs: leavesRoom ? [target] : [], logging: message)
        return remaining
    }

    /// The organiser drops a whole entry while registration is open; every member leaves the room.
    func removeEntry(id: String, entryID: String) async throws {
        let detail = try organized(id)
        guard let entry = detail.entry(id: entryID) else { throw AppError.entryNotFound }
        guard detail.tournament.status == .registration else { throw AppError.registrationClosed }
        let entries = detail.entries.filter { $0.id != entryID }
        let updated = counting(detail.replacing(entries: entries),
                               entries: entries.count,
                               departed: entry.members.contains { $0.userId != detail.tournament.organizerUserId })
        noteRemoval(of: entry.members.filter { !$0.isManual }.map(\.userId), from: detail, entryID: nil)
        depart(updated,
               userIDs: entry.members.map(\.userId),
               logging: "Tournament \(id): entry \(entryID) removed by the organiser")
    }

    /// The open tournaments whose room the caller is in, organiser or player, against `AppConfig.Tournaments.maxPerUser`.
    var openInRoomsCount: Int {
        details.values.filter { isInRoom($0.tournament) && Self.isOpen($0.tournament) }.count
    }

    /// The backend's cap on open tournaments per user, judged before the room's own conditions; a caller with a row in
    /// this room already (the organiser, or a repeat whose answer was lost) is let through to those conditions.
    private func requireRoomSlot(_ detail: TournamentDetail) throws {
        guard !isInRoom(detail.tournament) else { return }
        guard openInRoomsCount < AppConfig.Tournaments.maxPerUser else { throw AppError.tournamentMembershipLimit }
    }

    /// The root's conditions on an entering write, in the backend's order: registration open (status and
    /// deadline) and the caller not in yet.
    private func requireEnterable(_ detail: TournamentDetail) throws {
        let caller = MockTournamentFixtures.callerMarker
        guard detail.tournament.isRegistrationOpen(now: now()) else { throw AppError.registrationClosed }
        guard detail.entry(containing: caller) == nil else { throw AppError.alreadyEntered }
    }

    /// Somebody the organiser took out does not come back by themselves: the backend answers that before it
    /// reads anything else for an entering route, in the words of the route (`failure`).
    private func requireNotRemoved(from tournamentID: String, as failure: TournamentRemovalFailure) throws {
        guard !isRemoved(MockTournamentFixtures.callerMarker, from: tournamentID) else {
            throw AppError.tournamentRemoval(failure)
        }
    }

    /// Like the backend: the organiser's removal is remembered on the tournament and bars it whole, a captain's
    /// on the team and bars that team alone; the organiser's own account is never marked, and neither is a
    /// player who leaves by themselves or one added by hand. `entryID` is `nil` where a whole entry went, which
    /// only the organiser removes.
    private func noteRemoval(of userIDs: [String], from detail: TournamentDetail, entryID: String?) {
        let people = Set(userIDs).subtracting([detail.tournament.organizerUserId])
        guard !people.isEmpty else { return }
        if detail.tournament.isOrganized(by: MockTournamentFixtures.callerMarker) {
            removedFromTournament[detail.id, default: []].formUnion(people)
        } else if let entryID {
            removedFromEntry[entryID, default: []].formUnion(people)
        }
    }

    func isRemoved(_ userID: String, from tournamentID: String) -> Bool {
        removedFromTournament[tournamentID]?.contains(userID) == true
    }

    /// The players the organiser took out and has not let back, in the order of their ids.
    func removedUserIDs(from tournamentID: String) -> [String] {
        (removedFromTournament[tournamentID] ?? []).sorted()
    }

    /// The organiser took `userID` out, as their own removal on another device would: the mock has one actor, so
    /// this is how its caller comes to be the one removed.
    func removeAsOrganizer(_ userID: String, from tournamentID: String) {
        removedFromTournament[tournamentID, default: []].insert(userID)
    }

    /// The backend's `CANNOT_INVITE` on a tournament's invite, its two reasons in its order under the one answer
    /// the code allows: nobody invites a person the private group that hosts the tournament banned, and somebody
    /// the organiser took out is invited by the organiser alone, whose invite lets them back.
    func admitsInvite(of userID: String, into detail: TournamentDetail) throws {
        let wasRemoved = isRemoved(userID, from: detail.id)
        let byOrganizer = detail.tournament.isOrganized(by: MockTournamentFixtures.callerMarker)
        guard !isBannedByHostingGroup(userID, of: detail.tournament), byOrganizer || !wasRemoved else {
            throw AppError.tournamentRemoval(.inviteeOut)
        }
        guard wasRemoved else { return }
        removedFromTournament[detail.id]?.remove(userID)
        logger.info(.tournaments, "Tournament \(detail.id): the organiser's invite lets \(userID) back")
    }

    /// The root after an entry write. `myEntryId` stays nil: `resolved` recomputes it from the roster on the way out,
    /// so a swapped mock sign-in reads its own. The epoch moves once per departure of anyone but the organiser, as the
    /// backend bumps room and root in that transaction (the organiser stays in the room, so their entry moves nothing).
    /// A seed is an entry's place in registration order, as the backend numbers it on every read: an entry that
    /// went renumbers the ones behind it.
    private func counting(_ detail: TournamentDetail, entries count: Int, departed: Bool = false) -> TournamentDetail {
        let tournament = detail.tournament
        let seeded = detail.entries.enumerated().map { index, entry in entry.seeded(index + 1) }
        return detail.replacing(entries: seeded)
            .replacing(tournament: tournament.updatingEntries(count: count,
                                                              myEntryId: nil,
                                                              channelEpoch: departed ? tournament.channelEpoch + 1 : nil,
                                                              at: now()))
    }

    private func enter(_ detail: TournamentDetail, logging message: String) {
        store(detail)
        groups.admitToRoom(id: detail.id)
        groups.syncRoom(for: detail.tournament, memberCount: roomSize(of: detail))
        logger.info(.tournaments, message)
    }

    private func depart(_ detail: TournamentDetail, userIDs: [String], logging message: String) {
        store(detail)
        for userID in userIDs {
            groups.leaveRoom(id: detail.id, userID: userID == MockTournamentFixtures.callerMarker ? nil : userID)
        }
        groups.syncRoom(for: detail.tournament, memberCount: roomSize(of: detail))
        logger.info(.tournaments, message)
    }

    private func nextEntryID(in tournamentID: String) -> String {
        MockTournamentFixtures.entryID(tournamentID: tournamentID, index: 100 + entrySequence)
    }
}

private extension TournamentEntry {
    /// The entry at another place in registration order.
    func seeded(_ seed: Int) -> TournamentEntry {
        guard seed != self.seed else { return self }
        return TournamentEntry(id: id,
                               tournamentId: tournamentId,
                               name: name,
                               captainUserId: captainUserId,
                               members: members,
                               seed: seed,
                               status: status,
                               createdAt: createdAt)
    }
}
#endif
