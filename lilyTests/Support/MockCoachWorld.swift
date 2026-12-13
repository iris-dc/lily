import Foundation
@testable import lily

/// The coaches mock on a held clock, signed in as the test user.
@MainActor
struct MockCoachWorld {
    /// Sunday 6 December 2026, 10:00 in Berlin: "next Monday" is the 7th, "next Tuesday" the 8th, "next Thursday"
    /// the 10th, "next Saturday" the 12th and "yesterday" the 5th.
    nonisolated static let start = CoachTime.instant("2026-12-06", "10:00")

    let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    let logger = SpyLogger()
    let clock: DateClock
    let mock: MockCoachRepository

    init(callerIsCoach: Bool = false, now: Date = start) {
        let clock = DateClock(now)
        self.clock = clock
        mock = MockCoachRepository(identity: identity, logger: logger, callerIsCoach: callerIsCoach, now: { clock.now })
    }

    /// A request for Marta's private lesson under a fresh id.
    func martaRequest(_ day: String, _ time: String, note: String = "") -> BookingRequest {
        request(of: MockCoachFixtures.martaID,
                offerID: MockCoachFixtures.martaPrivateLessonID,
                at: CoachTime.instant(day, time),
                note: note)
    }

    /// A request for an offer as the world lists it now, so its terms are the ones the coach holds; an offer the
    /// world does not list is asked for as an hour without a price.
    func request(of coachID: String,
                 offerID: String,
                 at startsAt: Date,
                 note: String = "",
                 id: String = CoachOffer.newID()) -> BookingRequest {
        let offer = mock.storedCoaches[mock.key(for: coachID)]?.offer(id: offerID)
            ?? CoachOffer(id: offerID, name: "Offer", minutes: 60)
        return BookingRequest(coachID: coachID, offer: offer, startsAt: startsAt, note: note, clientBookingId: id)
    }

    /// The free flag of one of Marta's private-lesson starts; `nil` when the time is no start at all.
    func isFreeAtMarta(_ day: String, _ time: String) async throws -> Bool? {
        try await isFree(at: MockCoachFixtures.martaID, offerID: MockCoachFixtures.martaPrivateLessonID, day, time)
    }

    /// The free flag of one of the caller's own lesson starts, in a world where the caller is a coach.
    func isFreeAtOwnCoach(_ day: String, _ time: String) async throws -> Bool? {
        try await isFree(at: TestFixtures.user.id, offerID: MockCoachFixtures.callerLessonID, day, time)
    }

    /// The free flag of one start of a coach's offer; `nil` when the time is no start at all.
    func isFree(at coachID: String, offerID: String, _ day: String, _ time: String) async throws -> Bool? {
        let slots = try await mock.slots(coachID: coachID, offerID: offerID, from: CoachTime.day(day), days: 1)
        return slots.slots.first { $0.startsAt == CoachTime.instant(day, time) }?.free
    }

    /// A request for the pack of `sessions` an offer lists in the world as it stands, under a fresh id; a pack
    /// the world does not list is asked for at a made-up price.
    func packRequest(of coachID: String, offerID: String, sessions: Int = 5, id: String = CoachOffer.newID()) -> PackRequest {
        let offer = mock.storedCoaches[mock.key(for: coachID)]?.offer(id: offerID)
            ?? CoachOffer(id: offerID, name: "Offer", minutes: 60)
        let pack = offer.listedPacks.first { $0.sessions == sessions } ?? .fixture(sessions: sessions, euros: 100)
        return PackRequest(coachID: coachID, offer: offer, pack: pack, clientPackId: id)
    }

    /// A request for a session of Marta's private lesson taken from the caller's pack with her.
    func martaPackSession(_ day: String, _ time: String, id: String = CoachOffer.newID()) -> BookingRequest {
        var asked = request(of: MockCoachFixtures.martaID,
                            offerID: MockCoachFixtures.martaPrivateLessonID,
                            at: CoachTime.instant(day, time),
                            id: id)
        asked.packID = MockCoachFixtures.callerActivePackID
        return asked
    }

    /// Ends the two packs that name the caller's own lesson, as a coach does before taking the offer off or
    /// giving it another length: Piotr's request is declined and Mia's pack closed.
    func endOwnLessonPacks() async throws {
        _ = try await mock.decline(coachID: TestFixtures.user.id, id: MockCoachFixtures.piotrPackRequestID)
        _ = try await mock.close(coachID: TestFixtures.user.id, id: MockCoachFixtures.miaPackID)
    }

    /// Takes the four sessions Mia's pack has left, in a world where the caller is her coach: each a week after
    /// the one before, confirmed, as her requests and the caller's approvals would have left them. Answers the
    /// start of the last one; `nil` in a world without her pack.
    func bookRestOfMiasPack() -> Date? {
        guard let coach = mock.storedCoaches[MockCoachFixtures.callerMarker],
              let session = mock.storedBookings[MockCoachFixtures.miaSessionID] else {
            return nil
        }
        let starts = (1...4).map { session.startsAt + Double($0 * 7) * .day }
        for (week, start) in starts.enumerated() {
            let later = Booking(id: "later-\(week + 1)",
                                coach: coach,
                                bookerId: session.bookerId,
                                bookerName: session.bookerName,
                                offer: session.offer,
                                startsAt: start,
                                createdAt: clock.now)
            mock.storedBookings[later.id] = later.approving(at: clock.now)
                .takenFromPack(id: MockCoachFixtures.miaPackID, sessions: 5)
        }
        return starts.last
    }

    /// Puts a proposal by `side` on a stored booking, as the other person's own device would have made it:
    /// the caller is one side of a booking, and what the other side did has no route in a mock run.
    func plant(_ start: Date, by side: BookingRole, on bookingID: String) {
        guard let stored = mock.storedBookings[bookingID] else { return }
        mock.storedBookings[bookingID] = stored.proposing(.fixture(startsAt: start, for: stored, by: side, createdAt: clock.now))
    }
}
