import Foundation

/// The organiser's way back for a player they took out of the chat of a tournament past registration. The roster
/// names who plays, not who is in the chat, so the backend lists the organiser's own removals that stand; the list
/// is read with the detail and is what the roster's long press and the menu's page draw. Taking a removal back
/// puts nobody into the chat and tells nobody: the player rejoins by themselves, as after a leave of their own.
extension TournamentDetailViewModel {
    /// The players the organiser took out and may let back, the latest first; `nil` until the backend listed
    /// them or one was removed here.
    var roomRemovals: [RoomRemoval]? { room.removals }

    /// The list could not be read and there is none to show: the page offers another try.
    var roomRemovalsUnavailable: Bool { room.removals == nil && room.removalsUnavailable }

    /// Reads the list with every read of the detail, for the organiser of a tournament past registration alone.
    /// A failed read keeps what the screen holds and reports nothing: the detail is not the list's to fail, and
    /// the list's own page says what it could not load.
    func readRoomRemovals() async {
        guard permissions.canRemoveFromRoom, let caller = identity.currentUserID else { return }
        do {
            let listed = try await repository.roomRemovals(id: destination.id)
            guard caller == identity.currentUserID else { return }
            room.note(removals: listed)
            logger.debug(.tournaments, "Tournament \(destination.id): \(listed.count) removals from its chat stand")
        } catch {
            guard !AppError.isCancellation(error), caller == identity.currentUserID else { return }
            room.removalsUnavailable = true
            logger.warning(.tournaments, "Could not list the removals from the chat of tournament \(destination.id): \(error)")
        }
    }

    /// The removal of this player that the organiser may take back: one they made, which still stands.
    func removalToLetBack(_ member: EntryMember) -> RoomRemoval? {
        guard permissions.canRemoveFromRoom else { return nil }
        return room.removal(of: member.userId)
    }

    /// The organiser takes back their removal: the player may come back by themselves and is told nothing. A
    /// lost answer is read off the list, which no longer names somebody whose removal was taken back; a refusal
    /// a stale screen earned shows the fresh detail and list before its popup.
    func letBackIntoRoom(_ removal: RoomRemoval) async {
        guard permissions.canRemoveFromRoom, room.removal(of: removal.userId) != nil else { return }
        let what = "Let back into chat for tournament \(destination.id)"
        let isLetBack = await perform("Let back into chat",
                                      settling: { [self] error in
                                          await removalsReadBack.settle(what, despite: error) { fresh in
                                              fresh.removals.map { listed in !listed.contains { $0.userId == removal.userId } }
                                          }.isLanded
                                      },
                                      { [self] in
                                          try await repository.allowBackIntoRoom(id: destination.id, userID: removal.userId)
                                      })
        guard isLetBack else { return }
        logger.info(.tournaments, "Tournament \(destination.id): \(removal.userId) may come back into its chat")
        room.noteLetBack(removal.userId)
    }

    /// The chat's questions once the caller said yes, for every screen that asks one: the leave, the organiser's
    /// removal and the undo of it. The other questions are the detail's own.
    func confirmRoom(_ confirmation: TournamentConfirmation) async {
        switch confirmation {
        case .leaveRoom: await leaveRoom()
        case .removeFromRoom(let member): await removeFromRoom(member)
        case .letBackIntoRoom(let removal): await letBackIntoRoom(removal)
        case .cancel, .leave, .start, .removeEntry, .removePlayer: break
        }
    }

    /// The list is the authority on whose removal stands and the detail on who organises, so both are read back
    /// and shown after a lost answer and after the refusals a stale screen earns. Somebody the fresh detail no
    /// longer makes the organiser is not answered the list: the detail alone is shown then, and it says why.
    private var removalsReadBack: LostAnswer<(detail: TournamentDetail, removals: [RoomRemoval]?)> {
        LostAnswer(category: .tournaments,
                   logger: logger,
                   leavesOutcomeUnknown: { $0.leavesTournamentWriteOutcomeUnknown },
                   isWorthAnotherLook: { $0.isWorthAFreshDetail },
                   refetch: { [self] in
                       let detail = try await detailReadBack()
                       return (detail, try? await repository.roomRemovals(id: destination.id))
                   },
                   apply: { [self] in
                       accept($0.detail)
                       if let listed = $0.removals { room.note(removals: listed) }
                   })
    }
}
