import Foundation
import Testing
@testable import lily

/// Which section of My sessions a landing made for a request brings to the top of the page.
struct SentRequestTests {
    private let waiting = [Booking.fixture(id: "booking-1"), Booking.fixture(id: "booking-2")]
    private let packs = ["pack-1", "pack-2"]

    /// A session's request is shown where the sessions that wait for their coach stand, a pack's among the
    /// caller's packs.
    @Test func aRequestIsShownInTheSectionItsCardStandsIn() {
        #expect(SentRequest.session(id: "booking-2").section(waiting: waiting, packs: packs) == .waiting)
        #expect(SentRequest.pack(id: "pack-1").section(waiting: waiting, packs: packs) == .packs)
    }

    /// Until its card has arrived there is nothing to show: the page is asked once it has.
    @Test func aRequestWhoseCardHasNotArrivedAsksForNothingYet() {
        #expect(SentRequest.session(id: "booking-3").section(waiting: waiting, packs: packs) == nil)
        #expect(SentRequest.session(id: "booking-1").section(waiting: [], packs: packs) == nil)
        #expect(SentRequest.pack(id: "pack-3").section(waiting: waiting, packs: packs) == nil)
        #expect(SentRequest.pack(id: "booking-1").section(waiting: waiting, packs: packs) == nil, "an id is its kind's own")
    }
}
