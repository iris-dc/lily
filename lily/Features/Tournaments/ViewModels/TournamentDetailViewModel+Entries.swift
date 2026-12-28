import Foundation

/// Entering and leaving from the detail. Every write answers an entry alone, so the detail is fetched again
/// (`load(reportingFailures: false)`): the backend's count and the caller's entry are the authority. The backend moves
/// the caller's room in the same transaction, so Mine is reloaded and the Chats tab lists or drops the room at once. A
/// write whose answer was lost, and a refusal a stale detail earned, read the detail back (`LostAnswer`) so the control
/// and the popup agree with the backend; a landed write reports nothing. A read-back the backend answers with a 404
/// marks the tournament gone (`detailReadBack`).
extension TournamentDetailViewModel {
    /// Whether the caller may join this team: they may still enter and the team has a seat. A full tournament is no bar:
    /// joining a team adds no entry, and the backend's `joinTeamRoot` checks registration and not-entered only.
    func canJoin(_ entry: TournamentEntry) -> Bool {
        guard permissions.canJoinTeams, let tournament else { return false }
        return entry.isRegistered && !entry.isFull(teamSize: tournament.teamSize)
    }

    func join() async {
        await enter("Join") { [self] in try await repository.join(id: destination.id, teamName: nil) }
    }

    /// Answers whether the caller's team exists now, by the write's answer or the read-back, so the sheet closes on it.
    /// `onEntered` runs as soon as it does, before Mine reloads and the reminders are offered, so the sheet is gone
    /// when the system prompt comes up.
    @discardableResult
    func createTeam(named name: String, onEntered: () -> Void = {}) async -> Bool {
        let trimmed = name.asName
        return await enter("Create team", onEntered: onEntered) { [self] in
            try await repository.join(id: destination.id, teamName: trimmed)
        }
    }

    func joinTeam(_ entry: TournamentEntry) async {
        await enter("Join team") { [self] in try await repository.joinTeam(id: destination.id, entryID: entry.id) }
    }

    /// Whether the caller may bring players into this team: it is their own, invites are open (the bar's rule), and
    /// the team still has a seat. The Your team card offers "Invite players" on it.
    func mayInvitePlayers(to entry: TournamentEntry) -> Bool {
        guard permissions.canInvite, let tournament, tournament.myEntryId == entry.id else { return false }
        return entry.isRegistered && !entry.isFull(teamSize: tournament.teamSize)
    }

    /// The caller's own team, for the detail's Your team card: `nil` on an individual tournament or before they entered.
    var myTeam: TournamentEntry? {
        guard let tournament, tournament.isTeam, let entryID = tournament.myEntryId else { return nil }
        return detail?.entry(id: entryID)
    }

    /// Whether entries may still grow: add-by-name's window (status and deadline).
    var isRegistrationOpen: Bool {
        tournament?.isRegistrationOpen(now: now()) == true
    }

    /// Whether the caller may take a player out of this team: its captain or the organiser, while the entry stands
    /// and the tournament has not started. The deadline is no bar, as it is none to the backend's leave.
    func mayRemovePlayers(from entry: TournamentEntry) -> Bool {
        guard entry.isRegistered, tournament?.status == .registration else { return false }
        return role.isOrganizer || entry.isCaptain(identity.currentUserID)
    }

    /// Whether the caller may still add a player: the same people, while registration is open, the deadline
    /// included.
    func mayManage(_ entry: TournamentEntry) -> Bool {
        mayRemovePlayers(from: entry) && isRegistrationOpen
    }

    /// The captain adds a teammate who has no account, by name; the sheet closes when the fresh detail lists them.
    /// `clientMemberID` is the id the sheet chose for this player: the backend stores them under it, so the gate's
    /// repeat and a second tap after a lost answer add nobody twice, and landed means the team holds that id.
    @discardableResult
    func addPlayer(named name: String,
                   to entry: TournamentEntry,
                   clientMemberID: String,
                   onAdded: () -> Void = {}) async -> Bool {
        let trimmed = name.asName
        let memberID = EntryMember.manualID(forClientMemberID: clientMemberID)
        let added = await settleEntry("Add player",
                                      writing: { [self] in
                                          _ = try await repository.addMember(id: destination.id,
                                                                             entryID: entry.id,
                                                                             name: trimmed,
                                                                             clientMemberID: clientMemberID)
                                          logger.info(.tournaments,
                                                      "Tournament \(destination.id): player added to entry \(entry.id)")
                                      },
                                      landedWhen: { $0.entry(id: entry.id)?.contains(userID: memberID) == true })
        if added { onAdded() }
        return added
    }

    /// The captain or the organiser takes a player out of the team; the caller's own exit is `leave()`.
    func removePlayer(_ member: EntryMember, from entry: TournamentEntry) async {
        await settleEntry("Remove player",
                          writing: { [self] in
                              _ = try await repository.leave(id: destination.id, entryID: entry.id, userID: member.userId)
                              logger.info(.tournaments,
                                          "Tournament \(destination.id): \(member.userId) removed from entry \(entry.id)")
                          },
                          landedWhen: { $0.entry(id: entry.id)?.contains(userID: member.userId) != true })
    }

    /// The caller leaves their entry.
    func leave() async {
        guard let entryID = tournament?.myEntryId, let userID = identity.currentUserID else { return }
        let left = await settleEntry("Leave",
                                     writing: { [self] in
                                         _ = try await repository.leave(id: destination.id, entryID: entryID, userID: userID)
                                         logger.info(.tournaments, "Tournament \(destination.id) left (entry \(entryID))")
                                     },
                                     landedWhen: { !$0.tournament.hasEntered })
        guard left else { return }
        await myGroups.reload()
        // Mine is read from an index that may still list the room for a moment; an organiser keeps theirs.
        if !role.isOrganizer { myGroups.remove(id: destination.id) }
    }

    /// The organiser drops a whole entry while registration is open; the room moves for the entrants, not the caller.
    func removeEntry(_ entry: TournamentEntry) async {
        await settleEntry("Remove entry",
                          writing: { [self] in
                              try await repository.removeEntry(id: destination.id, entryID: entry.id)
                              logger.info(.tournaments, "Tournament \(destination.id): entry \(entry.id) removed")
                          },
                          landedWhen: { $0.entry(id: entry.id) == nil })
    }

    @discardableResult
    private func enter(_ action: String,
                       onEntered: () -> Void = {},
                       _ write: () async throws -> TournamentEntry) async -> Bool {
        let entered = await settleEntry(action,
                                        writing: { [self] in
                                            let entry = try await write()
                                            logger.info(.tournaments, "Tournament \(destination.id) joined as entry \(entry.id)")
                                        },
                                        landedWhen: { $0.tournament.hasEntered })
        guard entered else { return false }
        onEntered()
        await myGroups.reload()
        // Outside the gate, so Join is not left busy behind the system prompt through the token wait and the device POST.
        await pushOptIn.offerReminders()
        return true
    }

    /// One write that answers the whole detail and moves the tournament itself (Start, Cancel), through the gate
    /// and settled as an entry write is: the answer replaces the detail, a lost one or a refusal a stale detail
    /// earned is read back, and `intent` reads the fresh detail for what the write wanted.
    @discardableResult
    func settleWhole(_ action: String,
                     writing write: () async throws -> TournamentDetail,
                     landedWhen intent: (TournamentDetail) -> Bool) async -> Bool {
        let what = "\(action) for tournament \(destination.id)"
        return await perform(action,
                             settling: { [self] error in
                                 await entryReadBack.settle(what, despite: error) { intent($0) }.isLanded
                             },
                             { [self] in accept(try await write()) })
    }

    /// One entry write through the gate: the detail is fetched again after an answer, and read back after a lost one
    /// or a refusal; `intent` reads the fresh detail for what the write wanted. Answers whether the write landed.
    @discardableResult
    private func settleEntry(_ action: String,
                             writing write: () async throws -> Void,
                             landedWhen intent: (TournamentDetail) -> Bool) async -> Bool {
        let what = "\(action) for tournament \(destination.id)"
        return await perform(action,
                             settling: { [self] error in
                                 await entryReadBack.settle(what, despite: error) { intent($0) }.isLanded
                             },
                             { [self] in
                                 try await write()
                                 await load(reportingFailures: false)
                             })
    }

    /// The detail is the authority on entries, so it is read back and shown after a lost answer and after the refusals a
    /// stale detail earns, except the one no fresh detail explains (a second try-again). Read by the `+Room` file too.
    var entryReadBack: LostAnswer<TournamentDetail> {
        LostAnswer(category: .tournaments,
                   logger: logger,
                   leavesOutcomeUnknown: { $0.leavesTournamentWriteOutcomeUnknown },
                   isWorthAnotherLook: { $0.isWorthAFreshDetail },
                   refetch: { [self] in try await detailReadBack() },
                   apply: { [self] in accept($0) })
    }
}
