import Foundation

/// A new time and the coach's notes through the booking writer, each run as every booking write is. What the
/// backend answers is judged by the booking it sends, since an answer says how the booking stands and not which
/// write made it so: a proposal sent again is told from one that is refused, and a withdrawal the other side's
/// accept overtook from one that kept the session's time.
extension BookingWriter {
    /// A proposal has no repeat that answers it again: one sent a second time after its answer was lost is
    /// refused as one that exists already. Either way the booking read back tells: it carries this start as
    /// this side's proposal, or the write did not land.
    func propose(_ booking: Booking, startsAt: Date) async -> Booking? {
        let side = booking.role(of: identity.currentUserID)
        let proposed = await write("Proposing a new time for",
                                   booking,
                                   landedWhen: { $0.proposal?.startsAt == startsAt && $0.proposal?.by == side },
                                   repeatedAs: .proposalExists,
                                   { [repository] in try await repository.propose(id: booking.id, startsAt: startsAt) })
        if proposed != nil {
            logger.info(.coaches, "New time proposed for booking \(booking.id) by the \(side?.wireName ?? "caller")")
        }
        return proposed
    }

    /// The answer names the proposal the caller's copy of the booking carries, so one that replaced it is never
    /// taken unseen. Landed when the session stands confirmed at the proposed start with nothing left to answer.
    func acceptProposal(_ booking: Booking) async -> Booking? {
        let seen = booking.proposal
        let moved = await write("Accepting the new time of",
                                booking,
                                landedWhen: { $0.proposal == nil && $0.startsAt == seen?.startsAt && $0.status == .approved },
                                { [repository] in try await repository.acceptProposal(id: booking.id, proposalID: seen?.id) })
        if moved != nil { logger.info(.coaches, "Booking \(booking.id) moved to its proposed time") }
        return moved
    }

    /// The decline names the proposal the caller's copy carries too: another one is not turned down unseen.
    func declineProposal(_ booking: Booking) async -> Booking? {
        let seen = booking.proposal?.id
        let kept = await write("Declining the new time of",
                               booking,
                               landedWhen: { $0.proposal == nil && $0.startsAt == booking.startsAt },
                               { [repository] in try await repository.declineProposal(id: booking.id, proposalID: seen) })
        if kept != nil { logger.info(.coaches, "Booking \(booking.id) keeps its time: the proposed one was turned down") }
        return kept
    }

    /// Landed when no proposal is left to take back. The backend answers a withdrawal with nothing standing as
    /// it answers one that landed, so an accept that came first shows only in the booking: it stands at the
    /// proposed time. The caller gets that booking, and the log says which of the two happened.
    func withdrawProposal(_ booking: Booking) async -> Booking? {
        let settled = await write("Withdrawing the new time of",
                                  booking,
                                  landedWhen: { $0.proposal == nil },
                                  { [repository] in try await repository.withdrawProposal(id: booking.id) })
        guard let settled else { return nil }
        if settled.startsAt == booking.startsAt {
            logger.info(.coaches, "Booking \(booking.id) keeps its time: the proposed one was taken back")
        } else {
            logger.warning(.coaches, "Withdrawal of booking \(booking.id)'s new time was overtaken: the other side took it first")
        }
        return settled
    }

    /// Landed when the booking carries the draft's words. The log says whether they are the first or an edit,
    /// never what they are.
    func saveNotes(_ booking: Booking, _ draft: SessionNotesDraft) async -> Booking? {
        let saved = await write("Saving the notes of",
                                booking,
                                landedWhen: { $0.notes.map(draft.describes) ?? false },
                                { [repository] in try await repository.saveNotes(id: booking.id, draft) })
        if let saved {
            logger.info(.coaches, "Notes of booking \(booking.id) \(saved.notes?.updatedAt == nil ? "written" : "edited")")
        }
        return saved
    }

    /// Landed when the booking carries no notes.
    func removeNotes(_ booking: Booking) async -> Booking? {
        let bare = await write("Removing the notes of",
                               booking,
                               landedWhen: { $0.notes == nil },
                               { [repository] in try await repository.removeNotes(id: booking.id) })
        if bare != nil { logger.info(.coaches, "Notes of booking \(booking.id) removed") }
        return bare
    }
}
