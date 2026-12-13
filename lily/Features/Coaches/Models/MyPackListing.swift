import Foundation

/// One pack as "My packs" lists it for the person who asked for it: what its card says and what it offers. A
/// request waits for its coach and can be taken back; an approved pack says what it has left, leads on to the
/// booking while a session is left, and can be closed. A pack that ended, or stands in a way this build cannot
/// name, is not listed.
nonisolated struct MyPackListing: Identifiable, Hashable, Sendable {
    let pack: SessionPack

    /// Listed while the person who asked can still do something with it: take the request back, or close the pack.
    init?(_ pack: SessionPack) {
        guard pack.canWithdraw(as: .booker) || pack.canClose(as: .booker) else { return nil }
        self.pack = pack
    }

    var id: String { pack.id }
    /// A request the coach has not answered: the quieter card.
    var isWaiting: Bool { pack.canWithdraw(as: .booker) }
    var coachName: String { pack.shownCoachName }

    /// "Private lesson · 60 min": the offer the pack is of, as it stood at the request.
    var offerLine: String { Self.offerLine(of: pack) }

    /// The same of any pack, listed or not: the page a request's sheet turns into says it too.
    static func offerLine(of pack: SessionPack) -> String {
        AppBranding.Groups.caption([pack.offer.name, CoachOffer.lengthText(minutes: pack.offer.minutes)])
    }

    /// Under the offer: "5 sessions for €135" on a request, "2 of 5 left" on an approved pack, or that none is.
    var countLine: String {
        if isWaiting { return pack.terms.termsLine }
        typealias Copy = AppBranding.Coaches.PlayerPacks
        return pack.remaining > 0 ? Copy.left(pack.remaining, of: pack.sessions) : Copy.noneLeft
    }

    /// The share of an approved pack's sessions still to book, for its meter; `nil` on a request, which has none.
    var leftShare: Double? { isWaiting ? nil : pack.leftShare }

    /// "Waiting for Aylin", by the name the coach is called by; `nil` on an approved pack.
    var waitingLine: String? {
        isWaiting ? AppBranding.Coaches.PlayerPacks.waiting(for: pack.shownCoachName.calledName) : nil
    }

    var offersBooking: Bool { pack.canBook }
    var offersClose: Bool { pack.canClose(as: .booker) }
    var offersWithdraw: Bool { pack.canWithdraw(as: .booker) }
}
