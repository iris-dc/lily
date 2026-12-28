import Foundation
import Testing
@testable import lily

/// A copy of a purchase signed before the store took it back is refused as one that does not stand
/// (`PURCHASE_INVALID`), for its buyer too. On each way such a copy reaches the backend it is done with, nobody is
/// a member on the word of an answer read before the refund, and only the caller who asked hears of it.
@MainActor
struct PremiumStoreRefundedCopyTests {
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
        repository.claimVerdicts = ["signed-5": .premium(.notVerified)]
    }

    /// The caller was read as a member, and the store has taken the purchase back since.
    private func readAsAMemberBeforeTheRefund() async throws {
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        try await store.load()
        repository.stateResult = .success(.none)
    }

    /// The store hands an open purchase over by itself at a launch: refused, it is finished with the store, and
    /// neither the store's word nor the shell's run asks about it again.
    @Test func aCopyTheStoreSendsAtALaunchIsDoneWithQuietly() async {
        let copy = PremiumSamples.receipt(id: 5)
        store.listen()

        purchaser.send(copy)
        await settle(until: { purchaser.finished == [5] })
        purchaser.held = [copy]
        purchaser.send(copy)
        await store.settle()
        await drain()

        #expect(repository.claims == ["signed-5"] && purchaser.finished == [5])
        #expect(!store.isPremium && store.isKnown)
        #expect(logger.count(in: .premium, at: .warning, mentioning: "Purchase 5", "refused") == 1)
        #expect(logger.count(in: .premium, at: .error) == 0)
    }

    /// The shell's run finds the copy among what the store account holds, beside a record read before the
    /// refund: the refusal ends the run for nobody, and the member on record is read again.
    @Test func aCopyHeldAtALaunchIsRefusedQuietlyAndTheMemberOnRecordIsReadAgain() async throws {
        try await readAsAMemberBeforeTheRefund()
        purchaser.held = [PremiumSamples.receipt(id: 5, expires: PremiumSamples.muchLater)]

        await store.settle()
        await store.settle()

        #expect(repository.claims == ["signed-5"] && purchaser.finished == [5])
        #expect(!store.isPremium && store.isKnown && repository.stateCount == 2)
        #expect(logger.count(in: .premium, at: .warning, mentioning: "not settled") == 0)
    }

    /// "Restore purchases" posts the caller's own purchase whatever the record says: the caller asked, so they
    /// hear the refusal, and are no member by the answer read before the refund.
    @Test func aRestoredCopyEndsAStaleMembershipAndIsToldToTheCallerWhoAsked() async throws {
        try await readAsAMemberBeforeTheRefund()
        purchaser.held = [PremiumSamples.receipt(id: 5)]

        await #expect(throws: AppError.premium(.notVerified)) { try await store.restore() }

        #expect(repository.claims == ["signed-5"] && purchaser.finished == [5])
        #expect(!store.isPremium && store.isKnown && !store.boughtHere)
    }

    /// A purchase made here whose post failed stays open with the store; taken back before the store offers it
    /// again, it is refused, finished, and asked about no more.
    @Test func aClaimKeptAcrossAFailedPostIsDroppedOnceItIsRefused() async {
        let copy = PremiumSamples.receipt(id: 5)
        purchaser.purchaseResult = .success(.bought(copy))
        repository.claimVerdicts = [:]
        repository.claimFailures = [.network]
        await #expect(throws: AppError.premium(.activationFailed)) { _ = try await store.buy(PremiumSamples.monthly) }
        #expect(purchaser.finished.isEmpty, "paid, and open with the store")

        repository.claimVerdicts = ["signed-5": .premium(.notVerified)]
        purchaser.held = [copy]
        await store.settle()
        await store.settle()
        store.listen()
        purchaser.send(copy)
        await drain()

        #expect(repository.claims == ["signed-5", "signed-5"] && purchaser.finished == [5])
        #expect(!store.isPremium && store.isKnown)
    }

    /// The record cannot be read again: the caller is not known to be a member, rather than one on the old answer.
    @Test func aMemberWhoseRecordCannotBeReadAgainIsNotCalledOne() async throws {
        try await readAsAMemberBeforeTheRefund()
        repository.stateResult = .failure(.network)
        purchaser.held = [PremiumSamples.receipt(id: 5, expires: PremiumSamples.muchLater)]

        await store.settle()

        #expect(!store.isPremium && !store.isKnown)
        #expect(logger.count(in: .premium, at: .warning, mentioning: "unknown", "refused purchase") == 1)

        repository.stateResult = .success(.none)
        await store.settle()
        #expect(store.isKnown && !store.isPremium && repository.claims == ["signed-5"])
    }

    /// A purchase that is another account's says nothing of the caller's record: nothing is read again.
    @Test func aPurchaseRefusedAsAnotherAccountsReadsNothingAgain() async throws {
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        try await store.load()
        repository.claimVerdicts = ["signed-5": .premium(.notYours)]
        purchaser.held = [PremiumSamples.receipt(id: 5, for: "someone-else", expires: PremiumSamples.muchLater)]

        await store.settle()

        #expect(store.isPremium && repository.stateCount == 1)
    }
}
