import Foundation

/// What a session's page offers at a moment, and the conversation with the other side. The page's view hands
/// in the minute it is drawn at, so the controls leave when the start passes; a tap is judged by the page's own
/// clock.
extension SessionPageViewModel {
    /// The grid's actions at `moment`, the conversation among them only where one can be offered and a new
    /// time only for a side that may propose one.
    func actions(at moment: Date) -> [SessionAction] {
        guard let booking else { return [] }
        return booking.sessionActions(as: role, now: moment, offersChat: messaging.offersChat(for: booking, as: role))
    }

    /// "Where it stands" at `moment`.
    func steps(at moment: Date) -> [SessionStep] {
        booking.map { SessionTimeline.steps(for: $0, role: role, now: moment) } ?? []
    }

    /// Whether the page offers the coach's two answers at `moment`.
    func offersAnswer(at moment: Date) -> Bool { booking?.isAnswerable(by: role, now: moment) ?? false }

    /// What the page's foot calls off at `moment`, if anything.
    func cancel(at moment: Date) -> SessionCancel? { booking?.sessionCancel(for: role, now: moment) }

    /// The same four by the page's own clock: what a tap is judged by, whatever the screen drew a moment ago.
    var actions: [SessionAction] { actions(at: now()) }
    var steps: [SessionStep] { steps(at: now()) }
    var offersAnswer: Bool { offersAnswer(at: now()) }
    var cancel: SessionCancel? { cancel(at: now()) }

    /// What the system's calendar editor is filled in with.
    var calendarDraft: CalendarDraft? { booking?.calendarDraft(for: role) }

    /// Opens (or reopens) the conversation with the other side and hands it on to be pushed over the page. One
    /// that answers after the page was left, or after the caller's session, opens nothing.
    func message() async {
        guard let booking else { return }
        let asked = places.stand()
        guard let conversation = await messaging.conversation(for: booking, as: role),
              places.stillStands(asked, orDrop: "The conversation about booking \(bookingID)") else { return }
        onConversation(conversation)
    }
}
