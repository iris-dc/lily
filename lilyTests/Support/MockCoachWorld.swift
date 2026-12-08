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
        let slots = try await mock.slots(coachID: MockCoachFixtures.martaID,
                                         offerID: MockCoachFixtures.martaPrivateLessonID,
                                         from: CoachTime.day(day),
                                         days: 1)
        return slots.slots.first { $0.startsAt == CoachTime.instant(day, time) }?.free
    }
}
