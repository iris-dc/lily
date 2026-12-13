import Foundation
import Testing
@testable import lily

/// The mock's seeded packs, relative to now: what the coaches list on their offers, the two packs the caller
/// holds as the person who asked, the sessions that were taken from one of them, and the coach's side.
@MainActor
struct MockPackFixtureTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }
    private var caller: String { TestFixtures.user.id }

    /// Marta's private lesson in packs of five and ten and Aylin's running form check in a pack of five, each a
    /// little under its sessions one by one; nobody else lists a pack.
    @Test func theOffersListThePlansPacks() async throws {
        let coaches = try await mock.coaches(near: nil, type: nil)
        let listing = coaches.flatMap { coach in
            coach.offers.filter { $0.packs != nil }.map { "\(coach.displayName): \($0.name)" }
        }
        #expect(listing == ["Marta Kowalska: Private lesson", "Aylin Demir: Running form check"])

        let lesson = try #require(coaches[0].offer(id: MockCoachFixtures.martaPrivateLessonID))
        #expect(lesson.packs == [.fixture(sessions: 5, euros: 210), .fixture(sessions: 10, euros: 400)])
        #expect(lesson.listedPacks.map { lesson.saving(with: $0) } == [6, 11] && lesson.hasValidPacks)
        let running = try #require(coaches[2].offer(id: MockCoachFixtures.aylinRunningFormID))
        #expect(running.packs == [.fixture(sessions: 5, euros: 135)])
        #expect(running.saving(with: .fixture(sessions: 5, euros: 135)) == 10)
        #expect(coaches.flatMap(\.offers).allSatisfy { $0.hasValidPacks })
    }

    /// The caller holds an approved pack of five private lessons with Marta, of which three are taken, and a
    /// request for five running form checks that waits for Aylin; newest first, as the backend lists them.
    @Test func theCallerHoldsAnApprovedPackAndARequestThatWaits() async throws {
        let packs = try await mock.packs(as: .booker)
        try #require(packs.count == 2)
        let (waiting, running) = (packs[0], packs[1])

        #expect(packs.map(\.id) == [MockCoachFixtures.callerPendingPackID, MockCoachFixtures.callerActivePackID])
        #expect(packs.allSatisfy { $0.bookerId == caller && TestFixtures.isBackendEventId($0.id) })
        #expect(packs.allSatisfy { $0.id == $0.id.lowercased() }, "the shape of a client-chosen id")
        #expect(running.status == .active && running.coachId == MockCoachFixtures.martaID)
        #expect(running.coachName == "Marta Kowalska")
        #expect(running.offer == PackOffer(id: MockCoachFixtures.martaPrivateLessonID, name: "Private lesson", minutes: 60))
        #expect(running.sessions == 5 && running.price == Price(amount: 210, currencyCode: "EUR"))
        #expect(running.used == 3 && running.remaining == 2 && running.canBook, "two finished lessons and a confirmed one")
        #expect(running.createdAt == MockCoachWorld.start - 12 * .day && running.answeredAt == MockCoachWorld.start - 11 * .day)
        #expect(waiting.status == .pending && waiting.coachId == MockCoachFixtures.aylinID && waiting.coachName == "Aylin Demir")
        #expect(waiting.offer == PackOffer(id: MockCoachFixtures.aylinRunningFormID, name: "Running form check", minutes: 60))
        #expect(waiting.sessions == 5 && waiting.price == Price(amount: 135, currencyCode: "EUR"))
        #expect(waiting.used == 0 && waiting.remaining == 5 && waiting.answeredAt == nil)
        #expect(waiting.createdAt == MockCoachWorld.start - 3 * .hour)
    }

    /// The two finished lessons with Marta and the confirmed one she proposed a new time for were taken from
    /// the pack; the request that waits with her and the session with Aylin were asked for by themselves.
    @Test func threeOfTheCallersSessionsWereTakenFromThePack() async throws {
        let bookings = try await mock.bookings(as: .booker)
        let taken = bookings.filter { $0.packId != nil }

        #expect(Set(taken.map(\.id)) == [MockCoachFixtures.callerFinishedBookingID, MockCoachFixtures.callerNotedBookingID,
                                         MockCoachFixtures.callerNewTimeBookingID])
        #expect(taken.allSatisfy { $0.packId == MockCoachFixtures.callerActivePackID && $0.packSessions == 5 })
        #expect(taken.allSatisfy { $0.status == .approved && $0.offer.id == MockCoachFixtures.martaPrivateLessonID })
        let alone = bookings.filter { $0.packId == nil }
        #expect(Set(alone.map(\.id)) == [MockCoachFixtures.callerPendingBookingID, MockCoachFixtures.callerUpcomingBookingID])
        #expect(alone.allSatisfy { $0.packSessions == nil })
    }

    /// `-mock-coach`: the caller's lesson lists a pack of five, Piotr's request for it waits for the caller, and
    /// Mia holds an approved one from which her confirmed session was taken.
    @Test func withTheLaunchArgumentTheCoachHasARequestToAnswerAndAPackRunning() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true).mock
        let own = try #require(try await coaching.coach())
        let packs = try await coaching.packs(as: .coach)
        try #require(packs.count == 2)
        let (piotr, mia) = (packs[0], packs[1])

        let listed = own.offers[0].packs
        #expect(listed == [.fixture(sessions: 5, euros: 180)] && own.offers[0].saving(with: .fixture(euros: 180)) == 10)
        #expect(packs.map(\.id) == [MockCoachFixtures.piotrPackRequestID, MockCoachFixtures.miaPackID])
        #expect(packs.allSatisfy { $0.coachId == caller && $0.offer.id == MockCoachFixtures.callerLessonID && $0.sessions == 5 })
        #expect(packs.allSatisfy { $0.price == Price(amount: 180, currencyCode: "EUR") && $0.offer.name == "Lesson" })
        #expect(piotr.status == .pending && piotr.bookerName == "Piotr" && piotr.bookerId == MockCoachFixtures.personID("Piotr"))
        #expect(piotr.createdAt == MockCoachWorld.start - 4 * .hour && piotr.used == 0 && piotr.canAnswer(as: .coach))
        #expect(mia.status == .active && mia.bookerName == "Mia" && mia.bookerId == MockCoachFixtures.personID("Mia"))
        #expect(mia.used == 1 && mia.remaining == 4 && mia.canClose(as: .coach))
        #expect(mia.createdAt == MockCoachWorld.start - 6 * .day && mia.answeredAt == MockCoachWorld.start - 5 * .day)

        let received = try await coaching.bookings(as: .coach)
        let taken = received.filter { $0.packId != nil }
        #expect(taken.map(\.id) == [MockCoachFixtures.miaSessionID])
        #expect(taken.first?.packId == mia.id && taken.first?.packSessions == 5)
        #expect(try await coaching.packs(as: .booker).count == 2, "the caller's own packs stay")
    }

    /// Without the launch argument nobody asked the caller for anything, and the coach's side is no coach's.
    @Test func withoutTheLaunchArgumentThereIsNoCoachsSide() async {
        #expect(mock.storedPacks.count == 2)
        await #expect(throws: AppError.coachNotFound) { try await mock.packs(as: .coach) }
    }

    /// The fixtures hold whenever the mock starts: the confirmed sessions count however the week falls.
    @Test(arguments: ["2026-12-06 10:00", "2026-12-07 08:00", "2026-12-12 23:30", "2027-03-28 12:00", "2027-10-31 04:00"])
    func thePacksHoldWheneverTheWorldStarts(start: String) async throws {
        let parts = start.split(separator: " ").map(String.init)
        let coaching = MockCoachWorld(callerIsCoach: true, now: CoachTime.instant(parts[0], parts[1])).mock

        let mine = try await coaching.packs(as: .booker)
        let theirs = try await coaching.packs(as: .coach)
        #expect(mine.map(\.status) == [.pending, .active] && mine.map(\.used) == [0, 3], "\(start)")
        #expect(theirs.map(\.status) == [.pending, .active] && theirs.map(\.used) == [0, 1], "\(start)")
        #expect((mine + theirs).allSatisfy { $0.remaining == $0.sessions - $0.used })
    }
}
