import Foundation
import Testing
@testable import lily

/// When a run reads the caller's state again without a purchase to hand over: a "no member" answer that is old,
/// and one that could not be had at all.
@MainActor
struct PremiumStoreReadTests {
    private let repository = FakePremiumRepository()
    private let purchaser = FakePremiumPurchaser()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()

    /// What another store account bought for the caller is known to the backend alone: "no member" is asked
    /// again once it is old, and a member's record is not.
    @Test func aNonMembersStateIsReadAgainOnceItIsOld() async {
        let clock = DateClock(PremiumSamples.now)
        let store = PremiumStore(repository: repository,
                                 purchaser: purchaser,
                                 identity: identity,
                                 logger: logger,
                                 now: { clock.now })
        await store.settle()
        clock.advance(by: AppConfig.Premium.nonMemberReadInterval - 1)
        await store.settle()
        #expect(repository.stateCount == 1, "still fresh")

        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        clock.advance(by: 1)
        await store.settle()
        #expect(repository.stateCount == 2 && store.isPremium)

        clock.advance(by: AppConfig.Premium.nonMemberReadInterval)
        await store.settle()
        #expect(repository.stateCount == 2, "a member's running record is not read again")
    }

    /// A backend that serves no Premium leaves the state unknown, so no screen draws the offer.
    @Test func aStateThatCannotBeReadStaysUnknown() async {
        let store = PremiumStore(repository: repository, purchaser: purchaser, identity: identity, logger: logger)
        repository.stateResult = .failure(.premium(.unavailable))

        await store.settle()

        #expect(store.state == nil && !store.isKnown && !store.isPremium)
    }
}
