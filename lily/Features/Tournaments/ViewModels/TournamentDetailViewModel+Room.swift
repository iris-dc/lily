import Foundation

/// The chat of a tournament past registration. Until the start the room goes with the entry; after it a player
/// leaves the chat and its notifications and comes back on their own, their entry and matches untouched, and the
/// organiser takes a player out of it until they let them back (the `+RoomRemovals` file). The tournament the
/// backend answers says nothing of the room, so where the caller stands is Mine's word, else the room's own. The
/// writes go through the detail's gate like every other; a leave or a return whose answer was lost is read off
/// the room.
extension TournamentDetailViewModel {
    /// Where the caller stands to the chat. Nothing is asked where the room is not theirs to leave. Where it is,
    /// Mine's word that they hold it stands (the realtime session and Mine's reloads keep it current), then what
    /// the room last answered or a write here made of it; before either spoke, a Mine that answered in this run
    /// without such a room speaks for a departure, so a player who left is not shown a chat to open meanwhile.
    var roomStanding: TournamentRoomStanding {
        guard hasRoomOfItsOwn, !holdsRoom else { return .member }
        return room.read ?? (myGroups.hasLoaded ? .left : .member)
    }

    /// The caller left the chat on a detail reached from that chat; the view closes with it.
    var closesWithItsChat: Bool { room.closesScreen }

    /// Whether the room is the caller's own to leave and come back to (`Tournament.hasRoomOfItsOwn`).
    private var hasRoomOfItsOwn: Bool {
        tournament?.hasRoomOfItsOwn(for: identity.currentUserID) == true
    }

    /// Mine holds the room as the caller's. A room this device ended is not believed while Mine settles: an answer
    /// asked for before the leave may list it once more.
    private var holdsRoom: Bool {
        myGroups.heldRoom(id: destination.id)?.isMember == true && !rooms.hasEndedLocally(destination.id)
    }

    /// Asks the room where the caller stands, with every read of the detail: nothing where the room is not theirs
    /// to leave, and nothing while Mine holds it. A failed read changes nothing and reports nothing; the next read
    /// of the detail asks again, and a chat that will not open says so itself. A read the reader asked for
    /// (`askedByReader`) offers the way back again to somebody whose return was refused: the organiser may have
    /// let them back since, and the room cannot say so.
    func readRoom(askedByReader: Bool) async {
        guard hasRoomOfItsOwn, !holdsRoom, let caller = identity.currentUserID else { return }
        do {
            let holdsCaller = try await roomOpener.isMember(ofRoom: destination.id)
            guard caller == identity.currentUserID else { return }
            noteRoom(holdsCaller: holdsCaller, askedByReader: askedByReader)
            let answer = holdsCaller ? "holds" : "does not hold"
            logger.debug(.tournaments, "Tournament \(destination.id): its chat \(answer) the caller")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.tournaments, "Could not ask the chat of tournament \(destination.id) who it holds: \(error)")
        }
    }

    /// What a read of the room just said of the caller, for the chat opener: recorded where the room is theirs to
    /// leave, and answering whether the chat is theirs to open. Anywhere else the room goes with the entry or the
    /// organiser's role, and the chat opens as it always did.
    @discardableResult
    func noteRoomAnswer(holdsCaller: Bool) -> Bool {
        guard hasRoomOfItsOwn else { return true }
        noteRoom(holdsCaller: holdsCaller)
        if !holdsCaller {
            logger.info(.tournaments, "Tournament \(destination.id): its chat does not hold the caller; nothing opened")
        }
        return holdsCaller
    }

    /// The caller leaves the chat and its notifications; they stay in the tournament. The room goes everywhere on
    /// this device at once, so a chat under this screen closes on the way back as a left group's does.
    func leaveRoom() async {
        guard permissions.canLeaveRoom, let userID = identity.currentUserID else { return }
        let left = await settleRoom("Leave chat",
                                    writing: { [self] in try await repository.leaveRoom(id: destination.id, userID: userID) },
                                    landedWhen: { !$0 })
        guard left else { return }
        logger.info(.tournaments, "Tournament \(destination.id): the caller left its chat; the entry stands")
        room.read = .left
        // A read-back that found the caller out has ended the room already.
        if !rooms.hasEndedLocally(destination.id) {
            rooms.endRoomLocally(destination.id, reason: "the caller left the tournament's chat")
        }
        if destination.context == .fromChat { room.closesScreen = true }
    }

    /// The caller comes back into the chat they left. A removal that stands has no way back of the caller's
    /// own: the refusal says so, and the screen stops offering it until the reader reads the detail again
    /// themselves (`readRoom`). The room is fetched once more for Mine, whose index may lag behind the return, so
    /// the Chats tab lists it at once.
    func rejoinRoom() async {
        guard permissions.canRejoinRoom, let userID = identity.currentUserID else { return }
        let isBack = await settleRoom("Rejoin chat",
                                      writing: { [self] in
                                          do {
                                              try await repository.rejoinRoom(id: destination.id, userID: userID)
                                          } catch AppError.tournamentRoom(.removedFromChat) {
                                              room.read = .removed
                                              throw AppError.tournamentRoom(.removedFromChat)
                                          }
                                      },
                                      landedWhen: { $0 })
        guard isBack else { return }
        logger.info(.tournaments, "Tournament \(destination.id): the caller is back in its chat")
        room.read = .member
        do {
            _ = try await roomOpener.room(id: destination.id, whenUnavailable: .tournamentChatUnavailable)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.tournaments, "Could not place the chat of tournament \(destination.id) in Mine: \(error)")
        }
    }

    /// Whether the organiser may take this player out of the chat: once registration is over, anybody with an
    /// account but themselves, and nobody whose removal by them stands. The roster names who plays, not who is
    /// in the chat, so somebody who left by themselves is still offered: the removal then closes their way back,
    /// as the backend reads it.
    func mayRemoveFromRoom(_ member: EntryMember) -> Bool {
        guard permissions.canRemoveFromRoom, !member.isManual, member.deleted != true else { return false }
        return !isSelf(member.userId) && room.removal(of: member.userId) == nil
    }

    /// The organiser takes a player out of the chat until they let them back; the player stays in the
    /// tournament. Nothing of the detail changes, so a lost answer cannot be read off it: the failure is reported
    /// and a repeat is safe. The removal stands on this screen at once, and the backend's list is read after it.
    func removeFromRoom(_ member: EntryMember) async {
        guard mayRemoveFromRoom(member) else { return }
        let what = "Remove from chat for tournament \(destination.id)"
        let isOut = await perform("Remove from chat",
                                  settling: { [self] error in
                                      await entryReadBack.settle(what, despite: error) { _ in nil }.isLanded
                                  },
                                  { [self] in try await repository.removeFromRoom(id: destination.id, userID: member.userId) })
        guard isOut else { return }
        logger.info(.tournaments, "Tournament \(destination.id): \(member.userId) taken out of its chat; their entry stands")
        room.noteRemoved(member, at: now())
        await readRoomRemovals()
    }

    /// One write of the caller's own place in the room, through the gate. A lost answer is read off the room
    /// (`intent` reads whether it holds the caller); a refusal a stale detail earned shows the fresh detail and the
    /// room's word before its popup. Answers whether the write landed.
    private func settleRoom(_ action: String,
                            writing write: () async throws -> Void,
                            landedWhen intent: (Bool) -> Bool) async -> Bool {
        let what = "\(action) for tournament \(destination.id)"
        return await perform(action,
                             settling: { [self] error in
                                 await roomReadBack.settle(what, despite: error) { intent($0.holdsCaller) }.isLanded
                             },
                             write)
    }

    /// The detail says what a stale screen got wrong, the room whether it holds the caller: both are read back.
    private var roomReadBack: LostAnswer<(detail: TournamentDetail, holdsCaller: Bool)> {
        LostAnswer(category: .tournaments,
                   logger: logger,
                   leavesOutcomeUnknown: { $0.leavesTournamentWriteOutcomeUnknown },
                   isWorthAnotherLook: { $0.isWorthAFreshDetail },
                   refetch: { [self] in
                       let detail = try await detailReadBack()
                       let holdsCaller = try await roomOpener.isMember(ofRoom: destination.id)
                       return (detail, holdsCaller)
                   },
                   apply: { [self] in
                       accept($0.detail)
                       noteRoom(holdsCaller: $0.holdsCaller)
                   })
    }

    /// The room's own word on the caller. A room that does not hold them while Mine still lists it goes everywhere
    /// on this device, so no stale copy keeps offering a chat that would not open.
    private func noteRoom(holdsCaller: Bool, askedByReader: Bool = false) {
        room.note(holdsCaller: holdsCaller, askedByReader: askedByReader)
        guard !holdsCaller, holdsRoom else { return }
        rooms.endRoomLocally(destination.id, reason: "the tournament's chat does not hold the caller")
    }
}
