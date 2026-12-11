import Foundation
import Testing
@testable import lily

/// The fetch-ahead while its requests are out: how many may be, and what becomes of an answer that a change to
/// coaches overtook.
@MainActor
struct CoachPreloaderInFlightTests {
    private let repository = FakeCoachRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let changes = ChangeTracker()
    private let logger = SpyLogger()
    private let cache: InMemoryCoachCache
    private let preloader: CoachPreloader
    /// One card, of the fixture coach `coach-1`: what every test but the bound's offers.
    private let cards = [Booking.fixture()]

    /// Every request parks until its test lets it answer.
    init() {
        cache = InMemoryCoachCache(logger: logger)
        preloader = CoachPreloader(repository: repository,
                                   cache: cache,
                                   identity: identity,
                                   changes: changes,
                                   logger: logger)
        repository.coaches = ["coach-1": .fixture()]
        repository.coachHold.isEnabled = true
    }

    /// Lets the request that is out answer, and holds the one that follows it.
    private func answerAndHoldTheNext() {
        repository.coachHold.release()
        repository.coachHold.isEnabled = true
    }

    /// The bound is on what is out, not on one list: offered again while the first few are out, the list starts
    /// nothing more, and the rest follow once there is room.
    @Test func noMoreThanABoundedFewAreOutAtATime() async {
        let limit = AppConfig.Coaches.pagePreloadLimit
        let coaches = (1...limit + 2).map { Coach.fixture(id: "c-\($0)") }
        repository.coaches = Dictionary(uniqueKeysWithValues: coaches.map { ($0.id, $0) })
        let bookings = coaches.map { Booking.fixture(id: "b-\($0.id)", coach: $0) }

        preloader.preload(coachesOf: bookings)
        await settle(until: { repository.fetchedIDs.count == limit })
        preloader.preload(coachesOf: bookings)
        await drain()
        #expect(repository.fetchedIDs.count == limit, "a second offer finds no room while the first few are out")

        repository.coachHold.release()
        await settle(until: { coaches.prefix(limit).allSatisfy { cache.coach(id: $0.id) != nil } })
        await drain()
        preloader.preload(coachesOf: bookings)
        await settle(until: { coaches.allSatisfy { cache.coach(id: $0.id) != nil } })
        #expect(repository.fetchedIDs.count == limit + 2 && Set(repository.fetchedIDs).count == limit + 2, "none twice")
    }

    /// An answer asked for before anything of coaches changed may be older than the change: a page that has just
    /// found the coach gone took them out of the cache, and a late answer must not put them back. It is not kept,
    /// and the coach is asked for once more, since a list offered while the request was out started nothing and
    /// may not be offered again: the answer newer than the change is the one kept.
    @Test func anAnswerAChangeToCoachesOvertookIsDroppedAndAskedForAgain() async {
        let newer = Coach.fixture(sessionCount: 9)
        preloader.preload(coachesOf: cards)
        await settle(until: { repository.coachHold.isHolding })

        changes.recordChange()
        preloader.preload(coachesOf: cards)
        answerAndHoldTheNext()
        await settle(until: { repository.fetchedIDs.count == 2 && repository.coachHold.isHolding })
        #expect(cache.coach(id: "coach-1") == nil, "the answer older than the change is not kept")
        #expect(logger.count(in: .cache, at: .debug, mentioning: "coach-1", "before a change", "asked for again") == 1)

        repository.coaches["coach-1"] = newer
        repository.coachHold.release()
        await settle(until: { cache.coach(id: "coach-1") != nil })
        await drain()
        #expect(cache.coach(id: "coach-1") == newer, "the answer newer than the change is")
        #expect(repository.fetchedIDs == ["coach-1", "coach-1"], "the offer made meanwhile started nothing of its own")
    }

    /// One more request for each answer dropped, never a loop: an answer a second change overtook as well is
    /// left to the next list.
    @Test func aSecondChangeLeavesTheCoachToTheNextList() async {
        preloader.preload(coachesOf: cards)
        await settle(until: { repository.coachHold.isHolding })
        changes.recordChange()
        answerAndHoldTheNext()
        await settle(until: { repository.fetchedIDs.count == 2 && repository.coachHold.isHolding })

        changes.recordChange()
        repository.coachHold.release()
        await settle(until: { logger.count(in: .cache, at: .debug, mentioning: "coach-1", "before a change") == 2 })
        await drain()
        #expect(repository.fetchedIDs == ["coach-1", "coach-1"], "no third request")
        #expect(cache.coach(id: "coach-1") == nil)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "coach-1", "left to the next list") == 1)

        preloader.preload(coachesOf: cards)
        await settle(until: { cache.coach(id: "coach-1") != nil })
        #expect(repository.fetchedIDs.count == 3)
    }

    /// A dropped answer is asked for again only for the caller who asked: not once they are a guest, and not once
    /// their session ended.
    @Test func anAnswerDroppedForACallerWhoLeftIsNotAskedForAgain() async {
        preloader.preload(coachesOf: cards)
        await settle(until: { repository.coachHold.isHolding })
        changes.recordChange()
        identity.currentUserID = nil
        repository.coachHold.release()
        await drain()
        #expect(repository.fetchedIDs == ["coach-1"], "a guest asks for nothing")

        identity.currentUserID = TestFixtures.user.id
        repository.coachHold.isEnabled = true
        preloader.preload(coachesOf: cards)
        await settle(until: { repository.fetchedIDs.count == 2 && repository.coachHold.isHolding })
        changes.recordChange()
        preloader.sessionDidEnd()
        repository.coachHold.release()
        await drain()
        #expect(repository.fetchedIDs == ["coach-1", "coach-1"], "nothing is asked once the session ended")
        #expect(cache.coach(id: "coach-1") == nil)
    }
}
