import Foundation
import Testing
@testable import lily

/// The mock store and the mock backend keep Laurel's rules, so a mock run meets the refusals a real one does.
@MainActor
struct MockPremiumWorldTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private var purchaser: MockPremiumPurchaser { MockPremiumPurchaser(logger: logger) { PremiumSamples.now } }
    private var repository: MockPremiumRepository {
        MockPremiumRepository(identity: identity, logger: logger) { PremiumSamples.now }
    }

    private var token: UUID { AccountToken.token(for: TestFixtures.user.id) }

    @Test func theStoreSellsAYearlyAndAMonthlyPlanWithATrialUntilSomethingWasBought() async throws {
        let purchaser = purchaser
        let plans = try await purchaser.plans()
        #expect(plans.map(\.id) == AppConfig.Premium.productIDs)
        #expect(plans.map(\.period.unit) == [.year, .month])
        #expect(plans.allSatisfy { $0.trial == PremiumPlan.Period(unit: .week, count: 1) })
        #expect(plans[0].saving(against: plans[1]) != nil)

        _ = try await purchaser.purchase(plans[1], for: token)

        #expect(try await purchaser.plans().allSatisfy { $0.trial == nil })
        #expect(await purchaser.receipts().count == 1)
    }

    @Test func aPurchaseClaimedByItsAccountMakesItPremiumUntilTheTrialEnds() async throws {
        let purchaser = purchaser
        let repository = repository
        #expect(try await repository.state() == .none)
        let plan = try #require(try await purchaser.plans().first)
        guard case .bought(let receipt) = try await purchaser.purchase(plan, for: token) else {
            Issue.record("the mock store sells at once")
            return
        }

        let state = try await repository.claim(signedTransaction: receipt.signedTransaction)

        #expect(state.premium && state.subscription?.productId == plan.id && state.subscription?.source == .apple)
        #expect(state.subscription?.expiresAt == PremiumSamples.now.addingTimeInterval(7 * 24 * 3600))
        #expect(try await repository.state() == state)
        #expect(try await repository.claim(signedTransaction: receipt.signedTransaction) == state, "idempotent")
    }

    @Test func aPurchaseMadeForAnotherAccountIsRefused() async throws {
        let foreign = MockPremiumTransaction(productID: PremiumSamples.monthlyID,
                                             accountToken: AccountToken.token(for: "someone-else"),
                                             expires: PremiumSamples.later)
        let repository = repository

        await #expect(throws: AppError.premium(.notYours)) { try await repository.claim(signedTransaction: foreign.signed) }
        #expect(try await repository.state() == .none)
    }

    @Test(arguments: ["", "not a transaction"])
    func textTheStoreNeverSignedIsRefused(text: String) async {
        let repository = repository
        await #expect(throws: AppError.premium(.notVerified)) { try await repository.claim(signedTransaction: text) }
    }

    @Test func aProductThatIsNotOnSaleIsRefused() async {
        let other = MockPremiumTransaction(productID: "another.product", accountToken: token, expires: PremiumSamples.later)
        let repository = repository

        await #expect(throws: AppError.premium(.notVerified)) { try await repository.claim(signedTransaction: other.signed) }
    }

    @Test func anOlderPurchaseNeverReplacesANewerOneAndAnEndedOneIsNotPremium() async throws {
        let repository = repository
        let newer = MockPremiumTransaction(productID: PremiumSamples.yearlyID,
                                           accountToken: token,
                                           expires: PremiumSamples.muchLater)
        let older = MockPremiumTransaction(productID: PremiumSamples.monthlyID,
                                           accountToken: token,
                                           expires: PremiumSamples.later)
        _ = try await repository.claim(signedTransaction: newer.signed)

        let state = try await repository.claim(signedTransaction: older.signed)
        #expect(state.subscription?.expiresAt == PremiumSamples.muchLater)

        let ended = MockPremiumTransaction(productID: PremiumSamples.monthlyID,
                                           accountToken: AccountToken.token(for: "u-2"),
                                           expires: PremiumSamples.now.addingTimeInterval(-60))
        identity.currentUserID = "u-2"
        let lapsed = try await repository.claim(signedTransaction: ended.signed)
        #expect(!lapsed.premium && lapsed.subscription != nil)
    }

    /// `-mock-premium lapsed`: whoever the mock backend first meets had a trial that ended yesterday.
    @Test func aMockRunCanStartFromAnEndedTrial() async throws {
        let repository = MockPremiumRepository(identity: identity, logger: logger, startsLapsed: true) { PremiumSamples.now }

        let state = try await repository.state()

        #expect(!state.premium && state.memberNumber == 1)
        #expect(state.lapsed?.trial == true)
        #expect(state.lapsed?.expiresAt == PremiumSamples.now.addingTimeInterval(-24 * 3600))
    }

    @Test func aMemberKeepsTheNumberOfTheirPlaceAmongTheMembers() async throws {
        let repository = repository
        let first = MockPremiumTransaction(productID: PremiumSamples.monthlyID,
                                           accountToken: token,
                                           expires: PremiumSamples.later)
        #expect(try await repository.claim(signedTransaction: first.signed).memberNumber == 1)

        identity.currentUserID = "u-2"
        let second = MockPremiumTransaction(productID: PremiumSamples.monthlyID,
                                            accountToken: AccountToken.token(for: "u-2"),
                                            expires: PremiumSamples.later,
                                            isTrial: true)
        let state = try await repository.claim(signedTransaction: second.signed)
        #expect(state.memberNumber == 2 && state.subscription?.trial == true)
    }

    @Test func aGuestHasNoPremiumToAskAbout() async {
        identity.currentUserID = nil
        let repository = repository

        await #expect(throws: AppError.sessionExpired) { try await repository.state() }
    }
}

/// Whose a purchase is, in the mock as on the backend: every subscription has one holder, a purchase that names
/// no account follows it, a deleted account's goes once to whoever presents it first, and what the store took
/// back is refused to its buyer and binds no successor.
@MainActor
struct MockPremiumHoldersTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let repository: MockPremiumRepository
    private let purchaser: MockPremiumPurchaser

    private var token: UUID { AccountToken.token(for: TestFixtures.user.id) }

    init() {
        repository = MockPremiumRepository(identity: identity, logger: logger) { PremiumSamples.now }
        purchaser = MockPremiumPurchaser(logger: logger) { PremiumSamples.now }
    }

    /// A monthly plan bought by the caller in the mock store, claimed or not.
    private func bought(claiming: Bool = true) async throws -> PremiumReceipt {
        let plan = try #require(try await purchaser.plans().last)
        guard case .bought(let receipt) = try await purchaser.purchase(plan, for: token) else {
            throw AppError.unknown
        }
        if claiming { _ = try await repository.claim(signedTransaction: receipt.signedTransaction) }
        return receipt
    }

    /// The store renewed the caller's subscription on its own pages: the renewal names no account and is
    /// theirs, by the subscription on their record.
    @Test func aRenewalThatNamesNoAccountIsTakenForTheSubscriptionsHolder() async throws {
        let first = try await bought()
        let renewal = try #require(purchaser.renew(first, until: PremiumSamples.muchLater, keepingToken: false))
        #expect(renewal.accountToken == nil && renewal.id != first.id)
        #expect(await purchaser.receipts() == [renewal], "the period it replaces is held no more")

        let state = try await repository.claim(signedTransaction: renewal.signedTransaction)

        #expect(state.premium && state.subscription?.expiresAt == PremiumSamples.muchLater)
    }

    @Test func aPurchaseThatNamesNoAccountOfASubscriptionNobodyHoldsIsRefused() async throws {
        let stray = MockPremiumTransaction(productID: PremiumSamples.monthlyID,
                                           accountToken: nil,
                                           expires: PremiumSamples.later,
                                           id: 40)

        await #expect(throws: AppError.premium(.notYours)) { try await repository.claim(signedTransaction: stray.signed) }
        #expect(try await repository.state() == .none)
    }

    @Test func aRenewalThatNamesNoAccountOfAnothersSubscriptionIsRefused() async throws {
        let first = try await bought()
        let renewal = try #require(purchaser.renew(first, until: PremiumSamples.muchLater, keepingToken: false))
        identity.currentUserID = "u-2"

        await #expect(throws: AppError.premium(.notYours)) {
            try await repository.claim(signedTransaction: renewal.signedTransaction)
        }
    }

    /// An account that stands is never overridden: its purchase is refused to everybody else.
    @Test func aPurchaseOfAnAccountThatStandsIsRefusedToAnother() async throws {
        let receipt = try await bought()
        identity.currentUserID = "u-2"

        await #expect(throws: AppError.premium(.notYours)) {
            try await repository.claim(signedTransaction: receipt.signedTransaction)
        }
    }

    /// The buyer's account was deleted: the first account that presents the purchase takes the subscription,
    /// its repeat changes nothing, and everybody after is refused; the later renewals follow the successor.
    @Test func aDeletedAccountsPurchaseGoesOnceToWhoeverPresentsItFirst() async throws {
        let receipt = try await bought()
        repository.noteDeleted(userID: TestFixtures.user.id)

        identity.currentUserID = "u-2"
        let taken = try await repository.claim(signedTransaction: receipt.signedTransaction)
        #expect(taken.premium)
        #expect(try await repository.claim(signedTransaction: receipt.signedTransaction) == taken, "the winner's repeat")

        identity.currentUserID = "u-3"
        await #expect(throws: AppError.premium(.notYours)) {
            try await repository.claim(signedTransaction: receipt.signedTransaction)
        }

        identity.currentUserID = "u-2"
        let renewal = try #require(purchaser.renew(receipt, until: PremiumSamples.muchLater, keepingToken: true))
        let renewed = try await repository.claim(signedTransaction: renewal.signedTransaction)
        #expect(renewed.subscription?.expiresAt == PremiumSamples.muchLater, "still under the dead account's token")
    }

    /// A purchase the deleted account never claimed has no holder yet: it is taken while the account is gone.
    @Test func aDeletedAccountsUnclaimedPurchaseIsTakenToo() async throws {
        let receipt = try await bought(claiming: false)
        repository.noteDeleted(userID: TestFixtures.user.id)
        identity.currentUserID = "u-2"

        #expect(try await repository.claim(signedTransaction: receipt.signedTransaction).premium)
    }

    /// The store took the purchase back: the record ends, the store holds it no more, and a copy signed before
    /// the refund is refused as a purchase that does not stand, for its buyer too, instead of bringing Premium back.
    @Test func aRefundedPurchasePostedAgainIsRefusedForItsBuyerToo() async throws {
        let receipt = try await bought()
        #expect(try await repository.state().premium)

        purchaser.refund(receipt)
        repository.takeBack(transactionID: receipt.id)

        #expect(await purchaser.receipts().isEmpty)
        #expect(try await repository.state() == .none)
        await #expect(throws: AppError.premium(.notVerified)) {
            try await repository.claim(signedTransaction: receipt.signedTransaction)
        }
        #expect(try await repository.state() == .none)
    }

    /// Whose it is comes first, as on the backend: to another account that stands beside the buyer the refunded
    /// purchase is another's, as it was before the refund.
    @Test func aRefundedPurchaseStaysAnotherAccountsToAStranger() async throws {
        let receipt = try await bought()
        repository.takeBack(transactionID: receipt.id)
        identity.currentUserID = "u-2"

        await #expect(throws: AppError.premium(.notYours)) {
            try await repository.claim(signedTransaction: receipt.signedTransaction)
        }
    }

    /// No take binds a refunded purchase: the deleted buyer's successor is refused it and holds nothing by it,
    /// so the next account is not turned away as from a subscription somebody holds.
    @Test func aRefundedPurchaseOfADeletedAccountIsTakenByNobody() async throws {
        let receipt = try await bought()
        repository.takeBack(transactionID: receipt.id)
        repository.noteDeleted(userID: TestFixtures.user.id)

        for successor in ["u-2", "u-3"] {
            identity.currentUserID = successor
            await #expect(throws: AppError.premium(.notVerified)) {
                try await repository.claim(signedTransaction: receipt.signedTransaction)
            }
            #expect(try await repository.state() == .none)
        }
    }

    @Test func eachPurchaseInTheMockStoreStartsASubscriptionOfItsOwnAndARenewalKeepsIt() async throws {
        let first = try await bought(claiming: false)
        let second = try await bought(claiming: false)
        let renewal = try #require(purchaser.renew(second, until: PremiumSamples.muchLater, keepingToken: true))

        let subscriptions = [first, second, renewal].compactMap {
            MockPremiumTransaction(signed: $0.signedTransaction)?.subscriptionID
        }
        #expect(subscriptions[0] != subscriptions[1] && subscriptions[1] == subscriptions[2])
        #expect(renewal.accountToken == token)
    }
}
