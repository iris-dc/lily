import Foundation

/// The writes of a session's page that ask first: the approval, on the invitation's sheet, and the questions
/// before a decline, a cancel, and a proposed time's decline or withdrawal. A question is raised only while its
/// write could be sent and no other is out, and it remembers the booking it was raised over: the caller's word
/// is for that one, since the other side may act behind an open question. The word sends the write the page's
/// one way (`write(for:about:_:)`), which holds it against the booking as it then stands. An answer or a
/// decline is judged again by the page's own clock as well, since a question may stand open past the session's
/// start; a cancel that still stands as asked is sent also past it.
extension SessionPageViewModel {
    /// Approve on the page: the invitation's sheet where the person who booked can be written to, the approval
    /// at once where they cannot.
    func askToApprove() async {
        guard let booking, offersAnswer, !isWriting else { return }
        guard messaging.offersChat(for: booking, as: role) else { return await approve() }
        inviting = booking
    }

    /// The approval without a message.
    func approve() async {
        _ = await approve(message: nil)
    }

    /// The approval the invitation's sheet sends, with the coach's message or without one; answers whether it
    /// landed. It is the coach's word on the request the sheet was raised for. The sheet closes once the
    /// request is no longer one to answer: approved, or moved meanwhile, where nothing is sent and the page
    /// shows how it stands, or past its start, where nothing is sent either.
    func approve(message: String?) async -> Bool {
        guard !isWriting, let asked = inviting ?? booking else { return false }
        var outcome = WriteOutcome.unsent
        if offersAnswer {
            outcome = await write(for: asked) { [writer] in await writer.approve($0, message: message) }
        }
        if outcome == .moved {
            logger.warning(.coaches, "Booking \(asked.id) changed behind its approval; nothing is sent")
        }
        if isGone || !offersAnswer { inviting = nil }
        return outcome == .landed
    }

    /// A decline cannot be taken back, so it asks first.
    func askToDecline() {
        guard offersAnswer, !isWriting else { return }
        raise(.declineRequest)
    }

    /// The foot's cancel: nothing is sent before the caller's word, for a request the coach has not answered as
    /// for a confirmed session, since the other side is told of either (`SessionCancelQuestion` words the two).
    func askToCancel() {
        guard !isWriting, let asked = cancel else { return }
        raise(asked.confirmation)
    }

    /// Puts `question` to the caller about the booking on screen.
    func raise(_ question: SessionConfirmation) {
        asked = booking
        confirmation = question
    }

    /// The caller's word on a write that asked first, which holds for the booking the question named. One that
    /// was answered or moved behind the question, or whose proposed time is another by now, is not written on
    /// it: a cancel's question is put again where its words changed, a request that became a session, and is
    /// dropped with a word to the caller where the session only moved in time (`BookingWordGating`); any other
    /// is dropped, and the page shows what the caller is now asked.
    func confirm(_ confirmation: SessionConfirmation) async {
        guard let asked, !isWriting else { return }
        self.asked = nil
        switch confirmation {
        case .cancelSession, .cancelRequest:
            await callOff(asked)
        case .declineRequest:
            guard offersAnswer else { return }
            await send(confirmation, on: asked) { [writer] in await writer.decline($0) }
        case .declineProposal:
            guard answersProposal else { return }
            await send(confirmation, on: asked) { [writer] in await writer.declineProposal($0) }
        case .withdrawProposal:
            await withdrawProposal(asked)
        }
    }

    /// One confirmed write for the booking as its question named it; says so when the booking moved behind the
    /// question and nothing was sent.
    @discardableResult
    func send(_ confirmation: SessionConfirmation,
              on asked: Booking,
              _ write: (Booking) async -> Booking?) async -> WriteOutcome {
        let outcome = await self.write(for: asked, about: confirmation.word, write)
        if outcome == .moved {
            logger.warning(.coaches, "Booking \(asked.id) changed behind the question \(confirmation.rawValue); nothing is sent")
        }
        return outcome
    }

    /// The caller's word on the cancel's question. A booking that still stands as asked is called off, also
    /// past its start: the backend's refusal says what happened. One that moved is not, and the page shows it
    /// as it now stands, so a cancel of that is a new tap.
    private func callOff(_ asked: Booking) async {
        let written = await write(for: asked) { [writer] in await writer.cancel($0) }
        guard written == .moved, let booking else { return }
        confirmation = nil
        if words.asksAgain(toCancel: booking, after: asked, at: now()) { askToCancel() }
    }
}
