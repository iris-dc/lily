import Foundation
import Testing
@testable import lily

/// The purchase, its hand-over to the backend, and who a purchase may be claimed for.
@MainActor
struct PremiumStoreTests {
    private let repository = FakePremiumRepository()
    private let purchaser = FakePremiumPurchaser()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let store: PremiumStore

    init() {
        store = PremiumStore(repository: repository, purchaser: purchaser, identity: identity, logger: logger)
    }

    /// A store whose pause before a repeated claim takes no time.
    private func makeStoreThatNeverWaits() -> PremiumStore {
        PremiumStore(repository: repository, purchaser: purchaser, identity: identity, logger: logger, sleep: { _ in })
    }

    @Test func theStateIsTheBackendsAnswer() async throws {
        #expect(store.state == nil && !store.isPremium && !store.isKnown)
        repository.stateResult = .success(.premium(until: PremiumSamples.later))

        try await store.load()

        #expect(store.isPremium && store.isKnown && store.state == .premium(until: PremiumSamples.later))
    }

    /// A purchase that waits for someone's approval is the caller's own when it lands.
    @Test func aPurchaseLeftWaitingWasMadeHere() async throws {
        purchaser.purchaseResult = .success(.cancelled)
        _ = try await store.buy(PremiumSamples.yearly)
        #expect(!store.boughtHere, "a closed sheet bought nothing")

        purchaser.purchaseResult = .success(.pending)
        _ = try await store.buy(PremiumSamples.yearly)
        #expect(store.boughtHere && repository.claims.isEmpty)
    }

    @Test func aGuestIsAskedNothing() async throws {
        identity.currentUserID = nil

        try await store.load()
        await store.settle()
        try await store.restore()

        #expect(repository.stateCount == 0 && purchaser.receiptsCount == 0 && purchaser.restoreCount == 0)
        await #expect(throws: AppError.sessionExpired) { _ = try await store.buy(PremiumSamples.monthly) }
        #expect(purchaser.purchases.isEmpty)
    }

    @Test func aPurchaseIsMadeForTheCallerClaimedAndFinished() async throws {
        let receipt = PremiumSamples.receipt()
        purchaser.purchaseResult = .success(.bought(receipt))

        let outcome = try await store.buy(PremiumSamples.monthly)

        #expect(outcome == .bought(receipt))
        #expect(purchaser.purchases.map(\.token) == [AccountToken.token(for: TestFixtures.user.id)])
        #expect(repository.claims == [receipt.signedTransaction])
        #expect(purchaser.finished == [receipt.id])
        #expect(store.isPremium)
        #expect(logger.count(in: .premium, at: .info, mentioning: "Purchase 1", "claimed", TestFixtures.user.id) == 1)
    }

    @Test(arguments: [PremiumPurchaseOutcome.cancelled, .pending])
    func aPurchaseThatBoughtNothingClaimsNothing(outcome: PremiumPurchaseOutcome) async throws {
        purchaser.purchaseResult = .success(outcome)

        #expect(try await store.buy(PremiumSamples.monthly) == outcome)

        #expect(repository.claims.isEmpty && purchaser.finished.isEmpty && !store.isPremium)
    }

    @Test func aPurchaseTheStoreRefusedIsToldAsItIs() async {
        purchaser.purchaseResult = .failure(.premium(.purchaseFailed))

        await #expect(throws: AppError.premium(.purchaseFailed)) { _ = try await store.buy(PremiumSamples.monthly) }
        #expect(repository.claims.isEmpty)
    }

    /// Paid, and the backend did not answer: the copy says so, and the purchase stays open for the next try.
    @Test(arguments: [AppError.network, .premium(.activationFailed)])
    func aPaidPurchaseWhoseClaimWasLostStaysOpen(failure: AppError) async {
        purchaser.purchaseResult = .success(.bought(PremiumSamples.receipt()))
        repository.claimResult = .failure(failure)

        await #expect(throws: AppError.premium(.activationFailed)) { _ = try await store.buy(PremiumSamples.monthly) }

        #expect(purchaser.finished.isEmpty && !store.isPremium)
        #expect(logger.count(in: .premium, at: .error, mentioning: "Purchase 1", "not claimed") == 1)
    }

    /// A verdict is final: the store is told the purchase is done with, and nothing asks for it again.
    @Test(arguments: [AppError.premium(.notVerified), .premium(.notYours)])
    func aPurchaseTheBackendRefusedForGoodIsFinishedAndNotClaimedAgain(verdict: AppError) async {
        let receipt = PremiumSamples.receipt()
        purchaser.purchaseResult = .success(.bought(receipt))
        repository.claimResult = .failure(verdict)

        await #expect(throws: verdict) { _ = try await store.buy(PremiumSamples.monthly) }
        #expect(purchaser.finished == [receipt.id])
        #expect(logger.count(in: .premium, at: .warning, mentioning: "Purchase 1", "refused") == 1)

        purchaser.held = [receipt]
        await store.settle()
        #expect(repository.claims.count == 1)
    }

    @Test func restoringAsksTheStoreAndClaimsWhatItHoldsForTheCaller() async throws {
        purchaser.held = [PremiumSamples.receipt(id: 4), PremiumSamples.receipt(id: 5, for: "someone-else")]

        try await store.restore()

        #expect(purchaser.restoreCount == 1)
        #expect(repository.claims == ["signed-4"])
        #expect(store.isPremium)
    }

    /// The backend's certificate check or its write lost a race: the claim is made once more before anyone is told.
    @Test func aClaimThatLostARaceIsMadeOnceMore() async throws {
        let store = makeStoreThatNeverWaits()
        purchaser.purchaseResult = .success(.bought(PremiumSamples.receipt(id: 6)))
        repository.claimFailures = [.tryAgain]

        _ = try await store.buy(PremiumSamples.yearly)

        #expect(repository.claims == ["signed-6", "signed-6"] && store.isPremium && purchaser.finished == [6])
        #expect(logger.count(in: .premium, at: .info, mentioning: "retrying once") == 1)
    }

    @Test func aClaimThatLosesTwiceLeavesAPaidPurchaseToBeClaimedLater() async {
        let store = makeStoreThatNeverWaits()
        purchaser.purchaseResult = .success(.bought(PremiumSamples.receipt(id: 6)))
        repository.claimFailures = [.tryAgain, .tryAgain]

        await #expect(throws: AppError.premium(.activationFailed)) { _ = try await store.buy(PremiumSamples.yearly) }
        #expect(purchaser.finished.isEmpty, "it stays open with the store")
        #expect(repository.stateCount == 1, "the record was read once before anyone was told")
        #expect(store.boughtHere, "the purchase was made here, whenever it lands")
    }

    /// The backend commits before it answers: a claim whose answer was lost may have landed, and the record says.
    @Test func aClaimWhoseAnswerWasLostIsReadBackBeforeAnyoneIsTold() async throws {
        purchaser.purchaseResult = .success(.bought(PremiumSamples.receipt(id: 6)))
        repository.claimFailures = [.network]
        repository.stateResult = .success(.premium(until: PremiumSamples.later))

        let outcome = try await store.buy(PremiumSamples.yearly)

        #expect(outcome == .bought(PremiumSamples.receipt(id: 6)) && store.isPremium)
        #expect(repository.claims == ["signed-6"] && repository.stateCount == 1)
        #expect(purchaser.finished == [6], "a purchase on record is done with the store")
        #expect(logger.count(in: .premium, at: .info, mentioning: "on record", "no answer") == 1)
    }

    @Test func theSessionsEndForgetsWhatWasRefused() async {
        purchaser.held = [PremiumSamples.receipt(id: 4)]
        repository.claimResult = .failure(.premium(.notVerified))
        await store.settle()
        await store.settle()
        #expect(repository.claims == ["signed-4"], "refused for this session")

        store.sessionDidEnd()
        await store.settle()

        #expect(repository.claims == ["signed-4", "signed-4"], "another session asks for itself")
    }

    /// The caller asked: a purchase refused earlier in the launch is claimed again and its own refusal is told.
    @Test func restoringAsksAgainAboutAPurchaseRefusedEarlier() async throws {
        purchaser.held = [PremiumSamples.receipt(id: 4)]
        repository.claimResult = .failure(.premium(.notVerified))
        await store.settle()
        #expect(repository.claims == ["signed-4"])

        await #expect(throws: AppError.premium(.notVerified)) { try await store.restore() }
        #expect(repository.claims == ["signed-4", "signed-4"])

        repository.claimResult = .failure(.network)
        await #expect(throws: AppError.premium(.activationFailed)) { try await store.restore() }
    }

    @Test func theStoresPageThatCannotOpenIsTold() async {
        purchaser.manageError = .premium(.unavailable)

        await #expect(throws: AppError.premium(.unavailable)) { try await store.manage() }
        #expect(purchaser.manageCount == 1)
    }

    @Test func aPurchaseOrARestoredOneMadeHereIsKnownUntilTheSessionEnds() async throws {
        try await store.restore()
        #expect(!store.boughtHere, "a restore that found nothing made no member")

        purchaser.purchaseResult = .success(.bought(PremiumSamples.receipt()))
        _ = try await store.buy(PremiumSamples.yearly)
        #expect(store.boughtHere)

        store.sessionDidEnd()
        #expect(!store.boughtHere)
        purchaser.held = [PremiumSamples.receipt(id: 4)]
        try await store.restore()
        #expect(store.boughtHere)
    }

    @Test func aRestoreTheStoreRefusedClaimsNothing() async {
        purchaser.restoreError = .premium(.unavailable)
        purchaser.held = [PremiumSamples.receipt()]

        await #expect(throws: AppError.premium(.unavailable)) { try await store.restore() }
        #expect(repository.claims.isEmpty)
    }

    @Test func theSessionsEndForgetsTheState() async throws {
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        try await store.load()

        store.sessionDidEnd()

        #expect(store.state == nil && !store.isPremium)
    }

    @Test func anAnswerForAPreviousCallerIsDropped() async throws {
        purchaser.purchaseResult = .success(.bought(PremiumSamples.receipt()))
        repository.holdsRequests = true
        let store = store
        let buying = Task { try await store.buy(PremiumSamples.monthly) }
        await settle(until: { repository.isHolding })

        identity.currentUserID = "u-2"
        repository.releaseRequests()
        _ = try await buying.value

        #expect(store.state == nil)
    }
}
