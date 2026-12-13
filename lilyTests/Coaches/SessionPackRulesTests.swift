import Foundation
import Testing
@testable import lily

/// What each side may do with a pack as it stands, who the other person is, when a pack has ended and by whom,
/// and the order packs are listed in: the rules the screens offer their buttons by.
struct SessionPackRulesTests {
    private static let asked = Date(timeIntervalSince1970: 1_799_000_000)
    private let pending = SessionPack.fixture()

    /// The pack in each state a known status names, as the mock and the backend build them.
    private var states: [SessionPack] {
        let active = pending.approving(at: Self.asked + .hour)
        return [pending, active, pending.declining(at: Self.asked + .hour), pending.cancelling(at: Self.asked + .hour),
                active.closing(by: .coach, at: Self.asked + .day)]
    }

    @Test func aRequestStartsPendingWithNothingUsed() {
        #expect(pending.status == .pending && pending.used == 0 && pending.remaining == 5 && pending.sessions == 5)
        #expect(pending.coachId == "coach-1" && pending.coachName == "Marta Kowalska" && pending.bookerId == TestFixtures.user.id)
        #expect(pending.offer == PackOffer(id: Coach.fixture().offers[0].id, name: "Private lesson", minutes: 60))
        #expect(pending.price == Price(amount: 210, currencyCode: "EUR") && pending.terms == OfferPack.fixture())
        #expect(pending.answeredAt == nil && pending.closedAt == nil && pending.closedBy == nil)
    }

    @Test func eachStatusOffersEachSideItsOwnWrites() {
        let statuses = states.map(\.status)
        #expect(statuses == [.pending, .active, .declined, .cancelled, .closed])

        #expect(states.map { $0.canAnswer(as: .coach) } == [true, false, false, false, false], "the coach answers a request")
        #expect(states.map { $0.canAnswer(as: .booker) } == [false, false, false, false, false])
        #expect(states.map { $0.canWithdraw(as: .booker) } == [true, false, false, false, false], "its asker takes it back")
        #expect(states.map { $0.canWithdraw(as: .coach) } == [false, false, false, false, false])
        #expect(states.map { $0.canClose(as: .booker) } == [false, true, false, false, false], "either side closes a pack")
        #expect(states.map { $0.canClose(as: .coach) } == [false, true, false, false, false])
        #expect(states.map(\.canBook) == [false, true, false, false, false])
    }

    /// A side this build cannot name is offered nothing.
    @Test func anUnnamedSideMayDoNothing() {
        let stranger = BookingRole.unknown("operator")
        for pack in states {
            #expect(!pack.canAnswer(as: stranger) && !pack.canWithdraw(as: stranger) && !pack.canClose(as: stranger))
        }
    }

    @Test func anApprovedPackIsBookedFromWhileASessionIsLeft() {
        let active = pending.approving(at: Self.asked + .hour)

        #expect(active.counting(used: 4).canBook && active.counting(used: 4).remaining == 1)
        let full = active.counting(used: 5)
        #expect(!full.canBook && full.remaining == 0 && full.status == .active && full.canClose(as: .booker))
        #expect(active.counting(used: 7).remaining == 0 && active.counting(used: 7).used == 7, "never below nothing")
        #expect(active.counting(used: -1).used == 0 && !pending.counting(used: 0).canBook, "a request is not booked from")
    }

    @Test func aPackEndsWhenItIsDeclinedWithdrawnOrClosed() {
        let ended = states.map(\.endedAt)
        #expect(ended == [nil, nil, Self.asked + .hour, Self.asked + .hour, Self.asked + .day])
        let (declined, withdrawn, closed) = (states[2], states[3], states[4])
        #expect(declined.answeredAt == Self.asked + .hour && declined.closedAt == nil)
        #expect(withdrawn.answeredAt == nil && withdrawn.closedAt == Self.asked + .hour && withdrawn.closedBy == nil)
        #expect(closed.closedBy == .coach && closed.answeredAt == Self.asked + .hour, "the approval's time stays")
    }

    /// A pack whose every session took place is closed by nobody: ended like any closed pack, with no side named.
    @Test func aPackThatFinishedIsClosedByNobody() {
        let full = pending.approving(at: Self.asked + .hour).counting(used: 5)
        let finished = full.finishing(at: Self.asked + 30 * .day)

        #expect(finished.status == .closed && finished.closedBy == nil && finished.closedAt == Self.asked + 30 * .day)
        #expect(finished.endedAt == finished.closedAt && finished.used == 5 && finished.answeredAt == full.answeredAt)
        #expect(!finished.canBook && !finished.canClose(as: .booker) && !finished.canClose(as: .coach))
    }

    /// The backend's order of a list: the newest request first, two of one instant by their ids, ascending.
    @Test func packsAreListedNewestFirstAndByIdWithinOneInstant() {
        let early = SessionPack.fixture(id: "p-z", createdAt: Self.asked)
        let twin = SessionPack.fixture(id: "p-b", createdAt: Self.asked + .hour)
        let other = SessionPack.fixture(id: "p-a", createdAt: Self.asked + .hour)

        let listed = [early, twin, other].sorted(by: SessionPack.listsBefore)
        #expect(listed.map { $0.id } == ["p-a", "p-b", "p-z"])
        #expect(SessionPack.listsBefore(twin, early) && !SessionPack.listsBefore(early, twin))
        #expect(!SessionPack.listsBefore(twin, twin), "a strict order")
    }

    @Test func eachSideSeesTheOtherPerson() {
        let pack = SessionPack.fixture(bookerId: "u-piotr", bookerName: "Piotr")

        #expect(pack.role(of: "u-piotr") == .booker && pack.role(of: "coach-1") == .coach)
        #expect(pack.role(of: "someone") == nil && pack.role(of: nil) == nil)
        #expect(pack.counterpart(for: .booker) == SessionCounterpart(id: "coach-1", name: "Marta Kowalska", isDeleted: false))
        #expect(pack.counterpart(for: .coach) == SessionCounterpart(id: "u-piotr", name: "Piotr", isDeleted: false))
        #expect(pack.counterpart(for: .unknown("x")).id == "coach-1", "an unnamed side reads as the booker's")
        let gone = SessionPack.fixture(coach: .fixture(deleted: true))
        #expect(gone.counterpart(for: .booker).isDeleted && gone.shownCoachName != "Marta Kowalska")
    }

    @Test func aPackKnowsItsSessionsAndTheMarkerIsSwappedForTheCaller() {
        let session = Booking.fixture().takenFromPack(id: pending.id, sessions: 5)
        #expect(pending.holds(session) && !pending.holds(.fixture()))

        let stored = SessionPack.fixture(coach: .fixture(id: "marker"), bookerId: "u-piotr")
        #expect(stored.replacingUser("marker", with: "me").coachId == "me" && stored.replacingUser("marker", with: nil) == stored)
        #expect(SessionPack.fixture(bookerId: "marker").replacingUser("marker", with: "me").bookerId == "me")
    }

    /// A request describes the pack the backend stored for it, and no other.
    @Test func aRequestDescribesItsStoredPack() {
        let request = PackRequest.fixture()
        let coach = Coach.fixture(offers: [request.offer])
        let stored = SessionPack.fixture(id: request.clientPackId, coach: coach)

        #expect(request.describes(stored) && request.id == request.clientPackId)
        #expect(!request.describes(.fixture(id: "other", coach: coach)), "another id")
        #expect(!request.describes(.fixture(id: request.clientPackId, coach: .fixture(id: "coach-2", offers: [request.offer]))))
        #expect(!request.describes(.fixture(id: request.clientPackId, coach: coach, pack: .fixture(sessions: 10, euros: 400))))
        #expect(!PackRequest.fixture(pack: .fixture(euros: 200)).describes(stored), "another price")
        let otherOffer = Coach.fixture(offers: [.fixture(id: "another-offer")])
        #expect(!request.describes(.fixture(id: request.clientPackId, coach: otherOffer)), "another offer")
        let retimed = Coach.fixture(offers: [.fixture(minutes: 90, packs: request.offer.packs)])
        #expect(!request.describes(.fixture(id: request.clientPackId, coach: retimed)), "sessions of another length")
        #expect(PackRequest(coachID: "c", offer: .fixture(), pack: .fixture()).clientPackId.count == 36)
    }
}
