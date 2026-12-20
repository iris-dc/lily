import Foundation
import Testing
@testable import lily

/// What reaches the backend without a tap: the purchases the store holds at a launch, and the ones it sends.
@MainActor
struct PremiumStoreSettleTests {
    private let repository = FakePremiumRepository()
    private let purchaser = FakePremiumPurchaser()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let store: PremiumStore

    init() {
        store = PremiumStore(repository: repository,
                             purchaser: purchaser,
                             identity: identity,
                             logger: logger,
                             now: { PremiumSamples.now })
    }

    /// The common launch: the state is read once a session, and without a purchase on the device that is all.
    @Test func theStateIsReadOnceASessionAndNothingIsClaimedWithoutAPurchase() async {
        repository.stateResult = .success(.lapsed(at: PremiumSamples.now))

        await store.settle()
        await store.settle()

        #expect(repository.stateCount == 1 && repository.claims.isEmpty)
        #expect(store.state == .lapsed(at: PremiumSamples.now))
    }

    /// The store account's subscription was bought for another iskra account: it is not this caller's to claim.
    @Test func aPurchaseMadeForAnotherAccountIsLeftAlone() async {
        purchaser.held = [PremiumSamples.receipt(for: "someone-else"), PremiumSamples.receipt(id: 2, for: nil)]

        await store.settle()

        #expect(repository.stateCount == 1 && repository.claims.isEmpty && purchaser.finished.isEmpty)
    }

    @Test func aPurchaseTheBackendDoesNotReflectIsClaimed() async {
        purchaser.held = [PremiumSamples.receipt(id: 7)]

        await store.settle()

        #expect(repository.stateCount == 1)
        #expect(repository.claims == ["signed-7"])
        #expect(purchaser.finished == [7] && store.isPremium)
    }

    /// A renewal runs longer than the record: claimed. The record already running as long: one read, no claim.
    @Test func onlyAPurchaseThatRunsLongerThanTheRecordIsClaimed() async {
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        purchaser.held = [PremiumSamples.receipt(id: 1, expires: PremiumSamples.later)]

        await store.settle()
        #expect(repository.stateCount == 1 && repository.claims.isEmpty)

        purchaser.held = [PremiumSamples.receipt(id: 2, expires: PremiumSamples.muchLater)]
        await store.settle()
        #expect(repository.stateCount == 1, "the state is read once")
        #expect(repository.claims == ["signed-2"])
    }

    /// The backend keeps whole seconds; a store's date with a fraction is the same purchase, not a longer one.
    @Test func aRecordThatRunsAsLongToTheSecondIsNotClaimedAgain() async {
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        purchaser.held = [PremiumSamples.receipt(id: 1, expires: PremiumSamples.later.addingTimeInterval(0.6))]

        await store.settle()

        #expect(repository.claims.isEmpty)
    }

    /// A record whose subscription ran out is read again: it was renewed or it ended, and either is news.
    @Test func aRecordThatRanOutIsReadAgainAndOneStillRunningIsNot() async {
        let clock = DateClock(PremiumSamples.now)
        let store = PremiumStore(repository: repository,
                                 purchaser: purchaser,
                                 identity: identity,
                                 logger: logger,
                                 now: { clock.now })
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        await store.settle()
        await store.settle()
        #expect(repository.stateCount == 1, "still running")

        clock.now = PremiumSamples.later
        repository.stateResult = .success(.lapsed(at: PremiumSamples.later))
        await store.settle()
        #expect(repository.stateCount == 2 && !store.isPremium, "the trial ended while the app stayed open")

        await store.settle()
        #expect(repository.stateCount == 2, "an ended subscription has no more news")
    }

    @Test func aPurchaseTheBackendRefusedIsNotOfferedAgainInThisLaunch() async {
        repository.claimResult = .failure(.premium(.notVerified))
        purchaser.held = [PremiumSamples.receipt(id: 3)]
        await store.settle()
        #expect(repository.claims == ["signed-3"] && purchaser.finished == [3])

        store.listen()
        purchaser.send(PremiumSamples.receipt(id: 3))
        purchaser.send(PremiumSamples.receipt(id: 9))
        repository.claimResult = .success(.premium(until: PremiumSamples.later))
        await settle(until: { purchaser.finished == [3, 9] })

        #expect(repository.claims == ["signed-3", "signed-9"], "the refused one is passed over")
    }

    /// The backend may take a purchase without adopting it (an older one beside a running record): its answer
    /// never runs as long as the receipt, and asking at every run would earn the same.
    @Test func aPurchaseTheBackendTookWithoutAdoptingIsClaimedOnceASession() async {
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        repository.claimResult = .success(.premium(until: PremiumSamples.later))
        purchaser.held = [PremiumSamples.receipt(id: 2, expires: PremiumSamples.muchLater)]

        await store.settle()
        await store.settle()
        #expect(repository.claims == ["signed-2"])

        store.sessionDidEnd()
        await store.settle()
        #expect(repository.claims == ["signed-2", "signed-2"], "another session asks for itself")
    }

    /// A record that ran out beside a renewal the device holds: the claim's answer is the state, and the caller
    /// is never shown as no member in between.
    @Test func aRenewalTheDeviceHoldsIsClaimedInsteadOfReadingTheRunOutRecord() async {
        let clock = DateClock(PremiumSamples.now)
        let store = PremiumStore(repository: repository,
                                 purchaser: purchaser,
                                 identity: identity,
                                 logger: logger,
                                 now: { clock.now })
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        await store.settle()
        clock.now = PremiumSamples.later
        repository.stateResult = .success(.lapsed(at: PremiumSamples.later))
        repository.claimResult = .success(.premium(until: PremiumSamples.muchLater))
        purchaser.held = [PremiumSamples.receipt(id: 2, expires: PremiumSamples.muchLater)]

        await store.settle()

        #expect(repository.stateCount == 1 && repository.claims == ["signed-2"])
        #expect(store.state == .premium(until: PremiumSamples.muchLater))
    }

    /// The shell's run and the store's own word can meet on one purchase: the claim that is out is the only one.
    @Test func aPurchaseWhoseClaimIsOutIsNotClaimedASecondTime() async throws {
        try await store.load()
        purchaser.held = [PremiumSamples.receipt(id: 7)]
        store.listen()
        repository.holdsRequests = true

        let run = Task { await store.settle() }
        await settle(until: { repository.isHolding })
        purchaser.send(PremiumSamples.receipt(id: 7))
        await drain()
        let again = Task { await store.settle() }
        await drain()
        repository.releaseRequests()
        await run.value
        await again.value

        #expect(repository.claims == ["signed-7"] && purchaser.finished == [7])
    }

    @Test func aFailureIsLoggedAndTheNextRunTriesAgain() async {
        purchaser.held = [PremiumSamples.receipt()]
        repository.claimResult = .failure(.network)

        await store.settle()
        #expect(purchaser.finished.isEmpty)
        #expect(logger.count(in: .premium, at: .warning, mentioning: "not settled", TestFixtures.user.id) == 1)

        repository.claimResult = .success(.premium(until: PremiumSamples.later))
        await store.settle()
        #expect(repository.claims.count == 2 && purchaser.finished == [1] && store.isPremium)
    }

    @Test func aFailedReadOfTheStateClaimsNothing() async {
        purchaser.held = [PremiumSamples.receipt()]
        repository.stateResult = .failure(.premium(.unavailable))

        await store.settle()

        #expect(repository.claims.isEmpty)
        #expect(logger.count(in: .premium, at: .warning, mentioning: "not settled") == 1)
    }

    @Test func whatTheStoreSendsForTheCallerIsClaimed() async {
        store.listen()
        store.listen()

        purchaser.send(PremiumSamples.receipt(id: 9))
        await settle(until: { purchaser.finished == [9] })

        #expect(repository.claims == ["signed-9"] && purchaser.updatesCount == 1, "listening twice listens once")
        #expect(store.isPremium)
    }

    @Test func whatTheStoreSendsForAnotherAccountStaysOpen() async {
        store.listen()

        purchaser.send(PremiumSamples.receipt(id: 3, for: "someone-else"))
        await settle(until: { logger.hasLine(in: .premium, at: .info, mentioning: "Purchase 3", "left open") })

        #expect(repository.claims.isEmpty && purchaser.finished.isEmpty)
    }

    @Test func aSentPurchaseWhoseClaimFailedIsLoggedAndStaysOpen() async {
        repository.claimResult = .failure(.network)
        store.listen()

        purchaser.send(PremiumSamples.receipt(id: 6))
        await settle(until: { logger.hasLine(in: .premium, at: .warning, mentioning: "Purchase 6", "not claimed") })

        #expect(purchaser.finished.isEmpty && !store.isPremium)
    }
}
