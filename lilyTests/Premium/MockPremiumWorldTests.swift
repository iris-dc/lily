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
