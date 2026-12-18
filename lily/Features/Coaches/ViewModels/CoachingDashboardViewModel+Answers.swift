import Foundation

/// What a card of the Coaching pane does: it opens its session's page, and carries the coach's two answers to a
/// request, the cancel of a confirmed session, and the conversation with whoever booked, or asked for a pack. A
/// write is judged by the clock at the tap, whatever the card still shows, and it is the coach's word on the
/// booking as its card, its sheet or its question showed it: the pane's own copy is held against that by the
/// rule every such word goes by (`give`, `BookingWordGating`), so one from before the app's last return is read
/// first, and one that was answered or moved behind the word is not written on it.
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
    /// landed. It is the coach's word on the request the sheet was raised for, so a tap that reaches a sheet on
    /// its way out sends nothing again. The sheet closes once the pane no longer holds the request as one to
    /// answer: approved, or moved meanwhile, where nothing is sent and the pane shows how it stands, or past
    /// its start, where nothing is sent either.
    func approve(_ asked: Booking, message: String?) async -> Bool {
        let given = await give(asked, while: { $0.canAnswer(now: now()) }, { [writer] in
            await writer.approve($0, message: message)
        })
        if case .moved = given {
            logger.warning(.coaches, "Booking \(asked.id) changed behind its approval; nothing is sent")
        }
        if inviting?.id == asked.id, !isStillToAnswer(asked) { inviting = nil }
        return given == .landed
    }

    /// Whether the pane still holds `booking` as a request the coach may answer.
    private func isStillToAnswer(_ booking: Booking) -> Bool {
        copy(of: booking.id)?.booking.canAnswer(now: now()) ?? false
    }

    /// A decline cannot be taken back, so it asks first.
    func askToDecline(_ booking: Booking) {
        guard canAnswer(booking) else { return }
        declining = booking
    }

    /// The coach's word on the decline's question, which holds for the request as it stood then: `asked`. One
    /// the pane holds otherwise by now (withdrawn, or confirmed by a new time that was taken) is not declined
    /// on it, and the pane shows how it stands.
    func decline(_ asked: Booking) async {
        let given = await give(asked, while: { $0.canAnswer(now: now()) }, { [writer] in await writer.decline($0) })
        guard case .moved = given else { return }
        logger.warning(.coaches, "Booking \(asked.id) changed behind its decline's question; nothing is sent")
    }

    /// Cancelling a confirmed session tells the person who booked, so it asks first.
    func askToCancel(_ booking: Booking) {
        guard canCancel(booking) else { return }
        cancelling = booking
    }

    /// The coach's word on the cancel's question, which holds for the session as it stood then: `asked`. One
    /// the pane holds otherwise by now (called off, or moved to a new time the client took behind the question)
    /// is not cancelled on it. Where it moved in time the coach is told and the card shows it there, so a
    /// cancel of that is a new tap; where nothing is left to cancel the pane already shows it
    /// (`BookingWordGating.asksAgain`).
    func cancel(_ asked: Booking) async {
        let given = await give(asked, while: { $0.canCancel(now: now()) }, { [writer] in await writer.cancel($0) })
        guard case .moved(let fresh) = given else { return }
        cancelling = nil
        if words.asksAgain(toCancel: fresh, after: asked, at: now()) { askToCancel(fresh) }
    }

    /// How the coach's word on a booking ended.
    private enum Given: Equatable {
        case landed
        /// The writer reported why not.
        case refused
        /// Not sent: the booking no longer stands as the coach saw it, and is how the pane now holds it.
        case moved(Booking)
        /// Not sent: another word on the booking is out, the pane holds no copy it could go by, or the clock
        /// no longer allows it.
        case unsent
    }

    /// One write that is the coach's word on `asked`, the booking as they saw it. One word on a booking at a
    /// time. The pane's copy is held against it by the rule every such word goes by: one from before the app's
    /// last return is read first, and nothing is sent when that read fails, when the pane holds the booking no
    /// more, or holds it otherwise than `asked`; nor `while` the clock at the tap no longer allows the write.
    private func give(_ asked: Booking,
                      while mayStill: (Booking) -> Bool,
                      _ send: @escaping (Booking) async -> Booking?) async -> Given {
        guard busy.insert(asked.id).inserted else { return .unsent }
        defer { busy.remove(asked.id) }
        switch await words.standing(of: asked, about: .booking, in: self) {
        case .stands(let booking):
            guard mayStill(booking) else { return .unsent }
            return await write(on: booking) { await send(booking) } ? .landed : .refused
        case .moved(let fresh):
            return .moved(fresh)
        case .gone, .unread:
            return .unsent
        }
    }

    /// The pane left the screen under what it presents: another pane was landed on, or the root was shown
    /// anew by a landing. The invitation's sheet and the two questions go with it. The root keeps this model
    /// across panes, and a sheet's item that outlived its presenter would present the sheet again, unasked,
    /// when the pane came back, or over the page a landing put on it.
    func paneLeft() {
        (inviting, declining, cancelling) = (nil, nil, nil)
    }

    /// Whether a card offers the conversation with the person who booked: chat can be pulled from a build, and
    /// an account that is gone takes no message.
    func offersChat(for booking: Booking) -> Bool {
        messaging.offersChat(for: booking, as: .coach)
    }

    /// Opens the direct conversation with the person who booked, as a page on the tab's stack. Nothing opens
    /// where none is offered, while another is opening, or after a failure, which was reported; nor does a
    /// conversation that answers after the pane was left, or after the caller's session.
    func openChat(with booking: Booking) async {
        let asked = places.stand()
        guard let conversation = await messaging.conversation(for: booking, as: .coach),
              places.stillStands(asked, orDrop: "The conversation about booking \(booking.id)") else { return }
        onConversation(conversation)
    }

    /// Whether a card about `person`, who has no booking on it (they ask for a pack), offers the conversation
    /// with them, by the rule a session's card has.
    func offersChat(with person: SessionCounterpart) -> Bool {
        messaging.offersChat(with: person)
    }

    /// Opens the direct conversation with `person` the way a session's card opens its own: through the pane's
    /// one messenger, so a tap while any conversation is opening is dropped, as a page on the tab's stack, and
    /// only while the pane still stands for the caller who asked.
    func openChat(with person: SessionCounterpart) async {
        let asked = places.stand()
        guard let conversation = await messaging.conversation(with: person),
              places.stillStands(asked, orDrop: "The conversation with user \(person.id)") else { return }
        onConversation(conversation)
    }
}
