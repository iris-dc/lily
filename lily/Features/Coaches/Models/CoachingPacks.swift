import Foundation

/// The packs asked of the coach as the Coaching pane lays them out beside the bookings (`CoachingAgenda`): the
/// requests that wait for the coach's answer, the one that has waited longest first, and the approved packs
/// clients hold, the newest first, as the backend lists them. A function of the coach's side of the caller's packs
/// alone: a request has no start that passes, so the layout names no moment, and what a pack has left is the
/// backend's count.
nonisolated struct CoachingPacks: Equatable, Sendable {
    /// Requests the coach can still approve or decline: to answer beside the session requests.
    let requests: [CoachingPackRow]
    /// Approved packs, the ones with nothing left included: each stays until either side closes it, since a
    /// session cancelled before its start goes back into it.
    let held: [CoachingPackRow]

    /// `packs` in the backend's order, the newest first.
    init(packs: [SessionPack]) {
        requests = packs.filter { $0.canAnswer(as: .coach) }.reversed().map(CoachingPackRow.init)
        held = packs.filter { $0.canClose(as: .coach) }.map(CoachingPackRow.init)
    }

    /// How many packs wait for the coach's answer: counted beside the requests and the proposed times, in the
    /// number at "To answer" and in the pane's title.
    var toAnswerCount: Int { requests.count }
}

/// One pack on the Coaching pane as its card words it: who asked, which offer, what the pack is and what it has
/// left.
nonisolated struct CoachingPackRow: Identifiable, Equatable, Sendable {
    let pack: SessionPack

    init(_ pack: SessionPack) {
        self.pack = pack
    }

    var id: String { pack.id }

    /// The person who asked, as the coach's rows name them: the localized "Deleted user" once the account is gone.
    var client: SessionCounterpart { pack.counterpart(for: .coach) }

    /// "Lesson · 60 min": the offer as it stood at the request. The length keeps to one line, so a wrapped line
    /// breaks before it, never between the number and its unit.
    var offerLine: String {
        AppBranding.Groups.caption([pack.offer.name, CoachOffer.lengthText(minutes: pack.offer.minutes).unbroken])
    }

    /// "5 sessions for €180": what was asked for, in the words every screen says a pack's terms in.
    var terms: String { pack.terms.termsLine }

    /// "4 of 5 left": the words beside the meter, which fills with the pack's own share of what is left.
    var left: String {
        AppBranding.Coaches.CoachPacks.left(pack.remaining, of: pack.sessions)
    }
}
