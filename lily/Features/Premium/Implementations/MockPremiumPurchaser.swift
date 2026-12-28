import Foundation

#if DEBUG
/// The store in memory, so previews, UI tests and `-mock-events` runs sell Premium without the App Store: a yearly
/// and a monthly plan, each with a week's trial until something was bought, and every purchase goes through at once.
/// It renews and refunds what it holds when told to, as the real store does by itself. What it holds is lost with
/// the process, as a mock run's data is.
final class MockPremiumPurchaser: PremiumPurchasing {
    private(set) var held: [PremiumReceipt] = []
    private var nextID: UInt64 = 1
    private let logger: any Logging
    private let now: () -> Date

    init(logger: any Logging, now: @escaping () -> Date = { .now }) {
        self.logger = logger
        self.now = now
    }

    func plans() async throws -> [PremiumPlan] {
        let trial = held.isEmpty ? Fixture.trial : nil
        let yearlyByMonth = Price(amount: Fixture.yearlyPrice.amount / Decimal(AppConfig.Premium.monthsPerYear),
                                  currencyCode: Fixture.yearlyPrice.currencyCode)
        return [
            PremiumPlan(id: Fixture.yearlyID,
                        price: Fixture.yearlyPrice.amount,
                        displayPrice: Fixture.yearlyPrice.text,
                        monthlyDisplayPrice: yearlyByMonth.text,
                        period: PremiumPlan.Period(unit: .year, count: 1),
                        trial: trial),
            PremiumPlan(id: Fixture.monthlyID,
                        price: Fixture.monthlyPrice.amount,
                        displayPrice: Fixture.monthlyPrice.text,
                        monthlyDisplayPrice: Fixture.monthlyPrice.text,
                        period: PremiumPlan.Period(unit: .month, count: 1),
                        trial: trial),
        ]
    }

    func purchase(_ plan: PremiumPlan, for token: UUID) async throws -> PremiumPurchaseOutcome {
        let expires = Self.end(of: plan.trial ?? plan.period, from: now())
        let transaction = MockPremiumTransaction(productID: plan.id,
                                                 accountToken: token,
                                                 expires: expires,
                                                 isTrial: plan.trial != nil,
                                                 id: nextID)
        let receipt = hold(transaction)
        logger.info(.premium, "Mock store sold \(plan.id) as purchase \(receipt.id)")
        return .bought(receipt)
    }

    /// The next period of a subscription the store holds, as the store renews one by itself or as it is changed
    /// on the store's own pages: the same subscription, a transaction of its own, and no account named unless
    /// `keepingToken`. The period it replaces is held no more.
    @discardableResult
    func renew(_ receipt: PremiumReceipt, until expires: Date, keepingToken: Bool) -> PremiumReceipt? {
        guard let index = held.firstIndex(where: { $0.id == receipt.id }),
              let last = MockPremiumTransaction(signed: receipt.signedTransaction) else { return nil }
        held.remove(at: index)
        let renewal = MockPremiumTransaction(productID: last.productID,
                                             accountToken: keepingToken ? last.accountToken : nil,
                                             expires: expires,
                                             id: nextID,
                                             subscriptionID: last.subscriptionID)
        logger.info(.premium, "Mock store renewed purchase \(receipt.id) as \(nextID)")
        return hold(renewal)
    }

    /// The store took the purchase back (a refund): it holds it no more.
    func refund(_ receipt: PremiumReceipt) {
        held.removeAll { $0.id == receipt.id }
        logger.info(.premium, "Mock store refunded purchase \(receipt.id)")
    }

    private func hold(_ transaction: MockPremiumTransaction) -> PremiumReceipt {
        let receipt = PremiumReceipt(id: transaction.id,
                                     productID: transaction.productID,
                                     signedTransaction: transaction.signed,
                                     expires: transaction.expires,
                                     accountToken: transaction.accountToken)
        nextID = max(nextID, transaction.id) + 1
        held.append(receipt)
        return receipt
    }

    func receipts() async -> [PremiumReceipt] { held }

    /// Nothing arrives by itself in a mock run.
    func updates() -> AsyncStream<PremiumReceipt> {
        AsyncStream { $0.finish() }
    }

    func finish(_ receipt: PremiumReceipt) async {}

    func restore() async throws {}

    func manage() async {
        logger.info(.premium, "Mock store asked for its subscriptions page")
    }

    /// When a period that starts at `start` is over.
    static func end(of period: PremiumPlan.Period, from start: Date, calendar: Calendar = .current) -> Date {
        let component: Calendar.Component = switch period.unit {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        case .year: .year
        }
        return calendar.date(byAdding: component, value: period.count, to: start) ?? start
    }

    private enum Fixture {
        static let yearlyID = AppConfig.Premium.productIDs[0]
        static let monthlyID = AppConfig.Premium.productIDs[1]
        static let yearlyPrice = Price(amount: Decimal(string: "99.99") ?? 0, currencyCode: "PLN")
        static let monthlyPrice = Price(amount: Decimal(string: "29.99") ?? 0, currencyCode: "PLN")
        static let trial = PremiumPlan.Period(unit: .week, count: 1)
    }
}
#endif
