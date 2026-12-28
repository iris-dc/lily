import Foundation

/// The actions that write no entry and no match, shared by the menu and the in-body action row: opening the room's
/// chat and the organiser's cancel; and the read every write's read-back makes. Out of the main file, which is at
/// the type-body limit.
extension TournamentDetailViewModel {
    /// The room is a group under the tournament's id: `RoomChatOpener` fetches it (the chat needs the group as the
    /// backend holds it) and places a member room into Mine, as an accepted invite's is. The chat is pushed on the
    /// detail's own stack (`openedRoom`), so Back returns to the tournament rather than landing on the Chats list,
    /// like a profile's "Message". A room the fetch cannot answer — gone, or private and the caller not in it — is
    /// reported as the tournament's chat, never as a missing group. A room that no longer holds a player of a
    /// started tournament is not opened: the bar then offers the way back (`noteRoomAnswer`).
    func openChat() async {
        guard permissions.canOpenChat else { return }
        await performChat("Open chat") { [self] in
            do {
                let room = try await roomOpener.room(id: destination.id, whenUnavailable: .tournamentChatUnavailable)
                if noteRoomAnswer(holdsCaller: room?.isMember ?? true) { openedRoom = room }
            } catch AppError.tournamentChatUnavailable {
                noteRoomAnswer(holdsCaller: false)
                throw AppError.tournamentChatUnavailable
            }
        }
    }

    /// The organiser calls it off; the room stays, the lists learn of it. A cancel whose answer was lost is read
    /// back, as a start's is.
    func cancel() async {
        await settleWhole("Cancel",
                          writing: { [self] in
                              let cancelled = try await repository.cancel(id: destination.id)
                              logger.info(.tournaments, "Tournament \(cancelled.id) cancelled")
                              return cancelled
                          },
                          landedWhen: { $0.tournament.status == .cancelled })
    }

    /// The detail read back after a write. A 404 is the backend's word that the tournament is gone (deleted, or a
    /// private one the caller is no longer in): the screen learns it, and the error goes on, so the read settles
    /// nothing and the write's own failure stands.
    func detailReadBack() async throws -> TournamentDetail {
        do {
            return try await repository.tournament(id: destination.id)
        } catch AppError.tournamentNotFound {
            logger.info(.tournaments, "Tournament \(destination.id) is gone by the read after a write")
            markGone()
            throw AppError.tournamentNotFound
        }
    }

    /// What the screen's first frame showed, logged once per opened screen: on its first load, never from `init`,
    /// since a destination closure builds a model on every re-run and keeps only the first.
    func announceOpening() {
        guard !hasAnnouncedOpening else { return }
        hasAnnouncedOpening = true
        if detail != nil {
            logger.debug(.cache, "Tournament \(destination.id) opens on its cached detail")
        } else {
            logger.debug(.cache, "Tournament \(destination.id) opens with no cached detail to show")
        }
    }
}
