import Foundation

/// What a card of the Coaching pane does: it opens its session's page, and carries the coach's two answers to a
/// request, the cancel of a confirmed session, and the conversation with whoever booked, or asked for a pack. A
/// write is judged by the clock at the tap, whatever the card still shows; an approval by the list's own copy of
/// the request as well.
extension CoachingDashboardViewModel {
    /// A tap on a card: the session's own page, handed the booking as the card shows it for its first frame. The
    /// way to the person who booked is on that page.
    func open(_ booking: Booking) {
        onSession(SessionDestination(booking: booking, role: .coach))
    }

    func canAnswer(_ booking: Booking) -> Bool {
        booking.canAnswer(now: now()) && !busy.contains(booking.id)
    }

    func canCancel(_ booking: Booking) -> Bool {
        booking.canCancel(now: now()) && !busy.contains(booking.id)
    }

    /// Approve on a card: the invitation's sheet where the person who booked can be written to, the approval
    /// at once where they cannot.
    func askToApprove(_ booking: Booking) async {
        guard canAnswer(booking) else { return }
        guard offersChat(for: booking) else { return await approve(booking) }
        inviting = booking
    }

    /// The approval without a message.
    func approve(_ booking: Booking) async {
        _ = await approve(booking, message: nil)
    }

    /// The approval the invitation's sheet sends, with the coach's message or without one; answers whether it
    /// landed. The request is judged as the list holds it now, not as the sheet was raised with it, so a tap
    /// that reaches a sheet on its way out sends nothing again. The sheet closes once the request is no longer
    /// one to answer: approved, or moved meanwhile, which the popup said, or past its start, where nothing is
    /// sent.
    func approve(_ booking: Booking, message: String?) async -> Bool {
        guard !busy.contains(booking.id) else { return false }
        var landed = false
        if isStillToAnswer(booking) {
            landed = await write(on: booking) { [writer] in await writer.approve(booking, message: message) }
        }
        if inviting?.id == booking.id, !isStillToAnswer(booking) { inviting = nil }
        return landed
    }

    /// Whether the list still holds `booking` as a request the coach may answer.
    private func isStillToAnswer(_ booking: Booking) -> Bool {
        bookings.first { $0.id == booking.id }?.canAnswer(now: now()) ?? false
    }

    /// A decline cannot be taken back, so it asks first.
    func askToDecline(_ booking: Booking) {
        guard canAnswer(booking) else { return }
        declining = booking
    }

    func decline(_ booking: Booking) async {
        guard canAnswer(booking) else { return }
        await write(on: booking) { [writer] in await writer.decline(booking) }
    }

    /// Cancelling a confirmed session tells the person who booked, so it asks first.
    func askToCancel(_ booking: Booking) {
        guard canCancel(booking) else { return }
        cancelling = booking
    }

    func cancel(_ booking: Booking) async {
        guard canCancel(booking) else { return }
        await write(on: booking) { [writer] in await writer.cancel(booking) }
    }

    /// Whether a card offers the conversation with the person who booked: chat can be pulled from a build, and
    /// an account that is gone takes no message.
    func offersChat(for booking: Booking) -> Bool {
        messaging.offersChat(for: booking, as: .coach)
    }

    /// Opens the direct conversation with the person who booked, as a page on the tab's stack. Nothing opens
    /// where none is offered, while another is opening, or after a failure, which was reported.
    func openChat(with booking: Booking) async {
        if let conversation = await messaging.conversation(for: booking, as: .coach) { onConversation(conversation) }
    }

    /// Whether a card about `person`, who has no booking on it (they ask for a pack), offers the conversation
    /// with them, by the rule a session's card has.
    func offersChat(with person: SessionCounterpart) -> Bool {
        messaging.offersChat(with: person)
    }

    /// Opens the direct conversation with `person` the way a session's card opens its own: through the pane's
    /// one messenger, so a tap while any conversation is opening is dropped, and as a page on the tab's stack.
    func openChat(with person: SessionCounterpart) async {
        if let conversation = await messaging.conversation(with: person) { onConversation(conversation) }
    }
}
