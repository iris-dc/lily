import Foundation
import Testing
@testable import lily

/// The rules the backend holds packs to beyond who may write what, mirrored by the mock: the day's cap on
/// requests, the pack that is finished and closed by the read that meets it, the id of a lapsed request, and the
/// order of a list. On a held clock (`MockCoachWorld`).
@MainActor
struct MockPackBackendRulesTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }
    private let marta = MockCoachFixtures.martaID
    private let aylin = MockCoachFixtures.aylinID
    private let lesson = MockCoachFixtures.martaPrivateLessonID
    private let running = MockCoachFixtures.aylinRunningFormID
    private let activeID = MockCoachFixtures.callerActivePackID
    private let pendingID = MockCoachFixtures.callerPendingPackID
    private var caller: String { TestFixtures.user.id }

    /// Five requests within a day at most, whatever became of them: a withdrawal makes room among the waiting
    /// ones and gives none of the day's back, so asking and taking back ends at the cap. The seeded request to
    /// Aylin, three hours old, is the day's first. The wait is until the oldest of the five is a day old.
    @Test func atMostFiveRequestsAreMadeWithinADay() async throws {
        for _ in 0..<4 {
            let asked = try await mock.request(world.packRequest(of: marta, offerID: lesson, sessions: 10))
            _ = try await mock.cancel(coachID: marta, id: asked.id)
            world.clock.now += .hour
        }
        let sixth = world.packRequest(of: marta, offerID: lesson, sessions: 10)

        await #expect(throws: AppError.rateLimited(retryAfter: 17 * .hour)) { try await mock.request(sixth) }
        let waiting = try await mock.packs(as: .booker).filter { $0.status == .pending }
        #expect(waiting.map { $0.id } == [pendingID], "the waiting cap had room: the day's cap refused")
        let seeded = world.packRequest(of: aylin, offerID: running, id: pendingID)
        #expect(try await mock.request(seeded).id == pendingID, "a repeat is judged before any cap")

        world.clock.now += 17 * .hour - 1
        await #expect(throws: AppError.rateLimited(retryAfter: 1)) { try await mock.request(sixth) }
        world.clock.now += 1
        #expect(try await mock.request(sixth).status == .pending, "the oldest of the five is a day old")
        #expect(AppConfig.Coaches.maxPackRequestsPerDay == 5 && mock.storedPacks.count == 7)
    }

    /// The waiting cap is judged before the day's, as the backend judges them: with three waiting and the
    /// day's five made, the answer is the waiting cap's.
    @Test func theWaitingCapIsJudgedBeforeTheDays() async throws {
        _ = try await mock.request(world.packRequest(of: marta, offerID: lesson, sessions: 5))
        for _ in 0..<2 {
            let ten = try await mock.request(world.packRequest(of: marta, offerID: lesson, sessions: 10))
            _ = try await mock.cancel(coachID: marta, id: ten.id)
        }
        _ = try await mock.request(world.packRequest(of: marta, offerID: lesson, sessions: 10))
        let next = world.packRequest(of: marta, offerID: lesson, sessions: 10)

        await #expect(throws: AppError.tooManyPackRequests) { try await mock.request(next) }
        _ = try await mock.cancel(coachID: aylin, id: pendingID)
        await #expect(throws: AppError.rateLimited(retryAfter: 21 * .hour), "room among the waiting, none in the day") {
            try await mock.request(next)
        }
    }

    /// A pack whose every session is a confirmed booking that has started is finished. Until then it stays
    /// approved with none left; the read that meets it finished closes it, once, by nobody, and the
    /// conversation of the two is told of no close. A close sent to it afterwards answers it as it stands.
    @Test func aPackWhoseEverySessionTookPlaceIsClosedByTheReadThatMeetsIt() async throws {
        let fourth = try await mock.request(world.martaPackSession("2026-12-07", "16:00"))
        let fifth = try await mock.request(world.martaPackSession("2026-12-07", "18:00"))
        for id in [fourth.id, fifth.id] {
            mock.storedBookings[id] = mock.storedBookings[id]?.approving(at: world.clock.now)
        }
        let starts = mock.storedBookings.values.filter { $0.packId == activeID }.map { $0.startsAt }
        let last = try #require(starts.max())
        #expect(starts.count == 5)

        world.clock.now = last - 1
        let full = try await mock.pack(coachID: marta, id: activeID)
        #expect(full.status == .active && full.remaining == 0 && !full.canBook, "the last session has not started")

        world.clock.now = last
        let finished = try await mock.pack(coachID: marta, id: activeID)
        #expect(finished.status == .closed && finished.closedBy == nil && finished.closedAt == last && finished.used == 5)
        #expect(mock.storedPacks[activeID]?.status == .closed && finished.answeredAt == full.answeredAt)
        world.clock.now += .day
        #expect(try await mock.pack(coachID: marta, id: activeID) == finished, "closed once, when it was met")
        #expect(try await mock.close(coachID: marta, id: activeID) == finished, "a close finds it ended already")
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "pack", activeID, "closed", "every session") == 1)
        #expect(MockPackRows(pack: finished).earned == [.requested, .approved], "nobody closed it: no row says so")
    }

    /// A list closes the finished packs it meets too, and leaves the others as they are; a pack that finished
    /// and no read has met yet is still approved, and a close of it is its caller's.
    @Test func aListClosesTheFinishedPacksItMeets() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        let (mia, piotr) = (MockCoachFixtures.miaPackID, MockCoachFixtures.piotrPackRequestID)
        let last = try #require(coaching.bookRestOfMiasPack())
        coaching.clock.now = last

        let listed = try await coaching.mock.packs(as: .coach)
        #expect(listed.map { $0.id } == [piotr, mia] && listed.map { $0.status } == [.pending, .closed])
        #expect(listed.last?.closedBy == nil && listed.last?.closedAt == last && listed.last?.used == 5)

        let other = MockCoachWorld(callerIsCoach: true)
        let end = try #require(other.bookRestOfMiasPack())
        other.clock.now = end
        let closed = try await other.mock.close(coachID: caller, id: mia)
        #expect(closed.status == .closed && closed.closedBy == .coach, "not met by a read yet: the coach closed it")
    }

    /// A request whose row has lapsed is none: the id may be asked under again.
    @Test func aLapsedRequestsIdIsFreeAgain() async throws {
        _ = try await mock.cancel(coachID: aylin, id: pendingID)
        world.clock.now += AppConfig.Coaches.requestRetention

        let asked = try await mock.request(world.packRequest(of: aylin, offerID: running, id: pendingID))
        #expect(asked.status == .pending && asked.createdAt == world.clock.now && asked.closedAt == nil)
        #expect(try await mock.packs(as: .booker).map { $0.id } == [pendingID, activeID])
    }

    /// Two packs asked for at one instant are listed in the order of their ids, as the backend lists them.
    @Test func packsOfOneInstantAreListedInTheOrderOfTheirIds() async throws {
        let later = world.packRequest(of: marta, offerID: lesson, sessions: 10, id: "9ac4e700-0000-4000-8000-0000000000b0")
        let earlier = world.packRequest(of: marta, offerID: lesson, sessions: 5, id: "9ac4e700-0000-4000-8000-0000000000a0")
        _ = try await mock.request(later)
        _ = try await mock.request(earlier)

        let listed = try await mock.packs(as: .booker)
        #expect(listed.map { $0.id } == [earlier.clientPackId, later.clientPackId, pendingID, activeID])
    }

    /// The mock's rule as it has stood, pinned because "Get a pack" leans on it: a sheet that finds its pack
    /// approved asks for nothing and leaves another pack to a new sheet. A pack of the kind the caller holds
    /// approved is asked for like any other, as the backend takes it: only the requests that wait and the
    /// day's are capped. The new request waits beside the pack.
    @Test func anotherPackOfTheKindIsAskedForWhileOneIsApproved() async throws {
        let held = try #require(mock.storedPacks[activeID])
        #expect(held.status == .active && held.coachId == marta && held.offer.id == lesson)

        let another = try await mock.request(world.packRequest(of: marta, offerID: lesson, sessions: held.sessions))

        #expect(another.status == .pending && another.id != activeID && another.terms == held.terms)
        #expect(mock.storedPacks[activeID]?.status == .active)
    }
}
