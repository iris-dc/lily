import Foundation

/// A new time for the session on its own page: the way to the page of free starts for whoever may propose one,
/// the proposal that stands as the caller's side reads it, and its answers. Accept asks nothing; a decline and
/// a withdrawal ask first, and `confirm(_:)` sends them. Each goes the page's one way (`write(for:about:_:)`):
/// one write at a time, judged by the page's own clock at the tap, sent only while the proposal is still the
/// one the caller saw, the writer's answer taking the booking's place.
extension SessionPageViewModel {
    /// The proposal that stands at `moment`, as the side the caller is on reads it; `nil` while none stands.
    func proposedTime(at moment: Date) -> ProposedTime? {
        booking?.proposedTime(for: role, now: moment)
    }

    /// The same by the page's own clock: what a tap is judged by.
    var proposedTime: ProposedTime? { proposedTime(at: now()) }

    /// Whether an answer of the caller's stands over the grid at `moment`, the coach's to a request or either
    /// side's to a proposed time: Message is then a quiet button under it.
    func hasAnswerToGive(at moment: Date) -> Bool {
        offersAnswer(at: moment) || proposedTime(at: moment)?.part == .answers
    }

    /// Whether the caller's side answers the proposal that stands, and whether it may take its own back.
    var answersProposal: Bool { booking?.mustAnswerProposal(as: role, now: now()) ?? false }
    var withdrawsProposal: Bool { booking?.canWithdrawProposal(as: role, now: now()) ?? false }

    /// What "New time" leads on to: the booking on screen for the page of free starts, with the way back to
    /// this page for the booking as that page leaves it. `nil` for a side that may not propose.
    var newTimeDestination: NewTimeDestination? {
        guard let booking, booking.canPropose(as: role, now: now()) else { return nil }
        let handOver = SessionHandOver { [weak self] in self?.take($0) }
        return NewTimeDestination(booking: booking, role: role, handOver: handOver)
    }

    /// "New time": hands the booking on to the page of free starts, which is pushed over this one. Nothing for
    /// a side that may not propose, and nothing while a write is out.
    func pickNewTime() {
        guard !isWriting, let destination = newTimeDestination else { return }
        logger.info(.coaches, "New time asked for booking \(destination.booking.id) by the \(role.wireName)")
        onNewTime(destination)
    }

    /// The session moves to the proposed time; nothing is asked first. The tap is the caller's word on the
    /// proposal the card showed.
    func acceptProposal() async {
        guard answersProposal, let booking else { return }
        let outcome = await write(for: booking, about: .proposal) { [writer] in await writer.acceptProposal($0) }
        guard outcome == .moved else { return }
        logger.warning(.coaches, "Booking \(booking.id) changed behind its new time's accept; nothing is sent")
    }

    /// A decline cannot be taken back, so it asks first.
    func askToDeclineProposal() {
        guard answersProposal, !isWriting else { return }
        raise(.declineProposal)
    }

    /// The other side may be about to answer, so a withdrawal asks first.
    func askToWithdrawProposal() {
        guard withdrawsProposal, !isWriting else { return }
        raise(.withdrawProposal)
    }

    /// Takes back the caller's proposal that `asked` carried when the question was raised. The other side's
    /// accept may have come first: the backend then answers the session where it moved, the page shows it
    /// there, and says in a line why it is not where the question said it would stay.
    func withdrawProposal(_ asked: Booking) async {
        guard withdrawsProposal else { return }
        let outcome = await send(.withdrawProposal, on: asked) { [writer] in await writer.withdrawProposal($0) }
        guard outcome == .landed, let settled = booking, settled.startsAt != asked.startsAt else { return }
        tookNewTimeFirst = true
        logger.info(.coaches, "Booking \(settled.id) moved before its new time was taken back; its page says so")
    }

    /// Whether the page says that the proposed time was taken before the caller's withdrawal: while the booking
    /// on screen is the session as that left it and nothing new is proposed for it.
    func saysNewTimeWasTaken(at moment: Date) -> Bool {
        tookNewTimeFirst && proposedTime(at: moment) == nil
    }
}
