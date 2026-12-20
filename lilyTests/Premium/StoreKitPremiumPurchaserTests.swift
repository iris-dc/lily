import Foundation
import StoreKitTest
import Testing
@testable import lily

/// The StoreKit adapter against Xcode's local test store (`Premium.storekit`): no App Store, no account. The test
/// store serves only an app that is installed for development, and `ci.sh` builds unsigned, so the suite runs on
/// request: a signed build with `TEST_RUNNER_STOREKIT_OUT=<directory>` before `xcodebuild test`, which also leaves
/// the purchase's signed transaction there (`transaction.jws`) for a local Laurel to be tried with. One suite and
/// serialized, because the test store is the process's.
@MainActor
@Suite(.serialized, .enabled(if: storeKitOutputDirectory != nil))
struct StoreKitPremiumPurchaserTests {
    private let session: SKTestSession
    private let logger = SpyLogger()

    init() throws {
        session = try SKTestSession(configurationFileNamed: "Premium")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
    }

    /// The plans once the test store has taken its file in, which may follow the session by a moment.
    private func offered(by purchaser: StoreKitPremiumPurchaser) async throws -> [PremiumPlan] {
        var plans: [PremiumPlan] = []
        try await settle(untilAsync: {
            plans = try await purchaser.plans()
            return plans.count == AppConfig.Premium.productIDs.count
        })
        return plans
    }

    @Test func theStoreOffersBothPlansInOrderWithTheirTrial() async throws {
        let plans = try await offered(by: StoreKitPremiumPurchaser(logger: logger))

        try #require(plans.map(\.id) == AppConfig.Premium.productIDs)
        #expect(plans.map(\.period) == [PremiumPlan.Period(unit: .year, count: 1), PremiumPlan.Period(unit: .month, count: 1)])
        #expect(plans.map(\.price) == [Decimal(string: "99.99"), Decimal(string: "29.99")])
        #expect(plans.allSatisfy { $0.monthlyDisplayPrice?.isEmpty == false })
        #expect(plans.allSatisfy { $0.trial == PremiumPlan.Period(unit: .week, count: 1) && !$0.displayPrice.isEmpty })
        #expect(plans[0].saving(against: plans[1]) == 72)
    }

    @Test func aPurchaseCarriesTheAccountsTokenAndIsHeldUntilItEnds() async throws {
        let purchaser = StoreKitPremiumPurchaser(logger: logger)
        let plan = try #require(try await offered(by: purchaser).last)
        let token = AccountToken.token(for: "apple-tester")

        guard case .bought(let receipt) = try await purchaser.purchase(plan, for: token) else {
            Issue.record("the test store sells without a dialog")
            return
        }

        #expect(receipt.productID == plan.id && receipt.accountToken == token)
        if let directory = storeKitOutputDirectory {
            try receipt.signedTransaction.write(toFile: "\(directory)/transaction.jws", atomically: true, encoding: .utf8)
        }
        #expect(receipt.expires != nil && receipt.signedTransaction.split(separator: ".").count == 3, "a JWS")
        let held = await purchaser.receipts()
        #expect(held.map(\.id) == [receipt.id] && held.first?.accountToken == token)
        await purchaser.finish(receipt)
        #expect(try await purchaser.plans().allSatisfy { $0.trial == nil }, "the trial was taken")
    }
}

/// What the adapter decides without a store, so it runs in every gate.
@MainActor
struct StoreKitPremiumPurchaserOfflineTests {
    @Test func aPlanTheStoreWasNeverAskedForCannotBeBought() async {
        let purchaser = StoreKitPremiumPurchaser(logger: SpyLogger())

        await #expect(throws: AppError.premium(.unavailable)) {
            _ = try await purchaser.purchase(PremiumSamples.monthly, for: UUID())
        }
    }
}

/// Where a requested run leaves the signed transaction; `nil` in the gate, which skips the suite.
private var storeKitOutputDirectory: String? { ProcessInfo.processInfo.environment["STOREKIT_OUT"] }
