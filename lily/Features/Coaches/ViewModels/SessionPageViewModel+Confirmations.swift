import Foundation

/// The writes of a session's page that ask first, and the cancel at its foot. A question is raised only while
/// its write could be sent and no other is out; the caller's word sends it the page's one way (`write`). An
/// answer or a decline is judged again by the page's own clock, since a question may stand open past the
/// session's start; a cancel by the booking its question named, since the other side may act behind it.
extension SessionPageViewModel {
    /// A decline cannot be taken back, so it asks first.
    func askToDecline() {
        guard offersAnswer, !isWriting else { return }
        confirmation = .declineRequest
    }

    /// The foot's cancel: nothing is sent before the caller's word, for a request the coach has not answered as
    /// for a confirmed session, since the other side is told of either (`SessionCancelQuestion` words the two).
    func askToCancel() {
        guard !isWriting, let booking, let asked = cancel else { return }
        cancelAsked = booking
        confirmation = asked.confirmation
    }

    /// The caller's word on a write that asked first.
    func confirm(_ confirmation: SessionConfirmation) async {
        switch confirmation {
        case .cancelSession, .cancelRequest:
            await cancelAsAsked()
        case .declineRequest:
            guard offersAnswer else { return }
            await write { [writer] in await writer.decline($0) }
        case .declineProposal:
            guard answersProposal else { return }
            await write { [writer] in await writer.declineProposal($0) }
        case .withdrawProposal:
            await withdrawProposal()
        }
    }

    /// The caller's word on the cancel's question, which holds for the booking the question named. One that
    /// was answered or moved behind the question is not called off on it: the question is put again in the
    /// words of what the booking now is, or dropped where nothing is left to call off, which the page shows.
    /// One that still stands as asked is sent, also past its start: the backend's refusal says what happened.
    private func cancelAsAsked() async {
        guard let asked = cancelAsked, let booking, !isWriting else { return }
        cancelAsked = nil
        guard booking.standsAs(asked) else {
            confirmation = nil
            askToCancel()
            let outcome = confirmation == nil ? "nothing is left to cancel" : "the question is put again"
            logger.warning(.coaches, "Booking \(booking.id) changed behind its cancel's question: \(outcome)")
            return
        }
        await write { [writer] in await writer.cancel($0) }
    }
}
