import Foundation
import StoreKit
import UIKit

/// The App Store through StoreKit 2. Only transactions the device verified as the App Store's become receipts, and
/// the backend verifies each again before it grants anything; a revoked one, or one of a product that is not ours,
/// is passed over.
final class StoreKitPremiumPurchaser: PremiumPurchasing {
    private let productIDs: [String]
    private let logger: any Logging
    /// The store's products as last read: a purchase needs the product itself.
    private var products: [String: Product] = [:]
    /// The transactions behind the receipts handed out, until each is finished.
    private var unfinished: [UInt64: Transaction] = [:]

    init(productIDs: [String] = AppConfig.Premium.productIDs, logger: any Logging) {
        self.productIDs = productIDs
        self.logger = logger
    }

    func plans() async throws -> [PremiumPlan] {
        do {
            let found = try await Product.products(for: productIDs)
            products = Dictionary(found.map { ($0.id, $0) }) { first, _ in first }
        } catch {
            logger.error(.premium, "Store products failed to load: \(error)")
            throw Self.appError(for: error, fallback: .premium(.unavailable))
        }
        var plans: [PremiumPlan] = []
        for id in productIDs {
            guard let product = products[id], let plan = await Self.plan(from: product) else { continue }
            plans.append(plan)
        }
        logger.info(.premium, "Store offers \(plans.count) of \(productIDs.count) plans")
        return plans
    }

    func purchase(_ plan: PremiumPlan, for token: UUID) async throws -> PremiumPurchaseOutcome {
        guard let product = products[plan.id] else {
            logger.error(.premium, "Purchase of \(plan.id) asked before the store offered it")
            throw AppError.premium(.unavailable)
        }
        let result: Product.PurchaseResult
        do {
            result = try await product.purchase(options: [.appAccountToken(token)])
        } catch StoreKitError.userCancelled {
            return .cancelled
        } catch {
            logger.error(.premium, "Purchase of \(plan.id) failed: \(error)")
            throw Self.appError(for: error, fallback: .premium(.purchaseFailed))
        }
        switch result {
        case .success(let verification):
            guard let receipt = receipt(from: verification) else { throw AppError.premium(.notVerified) }
            return .bought(receipt)
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            logger.error(.premium, "Purchase of \(plan.id) ended in a way this build does not know")
            throw AppError.premium(.purchaseFailed)
        }
    }

    func receipts() async -> [PremiumReceipt] {
        var held: [PremiumReceipt] = []
        for await verification in Transaction.currentEntitlements {
            if let receipt = receipt(from: verification) { held.append(receipt) }
        }
        return held
    }

    func updates() -> AsyncStream<PremiumReceipt> {
        AsyncStream { continuation in
            let listening = Task { [weak self] in
                for await verification in Transaction.updates {
                    guard let self else { break }
                    if let receipt = self.receipt(from: verification) { continuation.yield(receipt) }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in listening.cancel() }
        }
    }

    func finish(_ receipt: PremiumReceipt) async {
        await unfinished.removeValue(forKey: receipt.id)?.finish()
    }

    /// A caller who closes the store's sign-in asked for nothing.
    func restore() async throws {
        do {
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            logger.info(.premium, "Restore closed by the caller")
        } catch {
            logger.error(.premium, "Restore failed: \(error)")
            throw Self.appError(for: error, fallback: .premium(.unavailable))
        }
    }

    /// The store's sheet over the scene in front; without one there is nowhere to raise it, and the caller is
    /// told rather than left with a tap that did nothing.
    func manage() async throws {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else {
            logger.warning(.premium, "No scene to raise the store's subscriptions page over")
            throw AppError.premium(.unavailable)
        }
        do {
            try await AppStore.showManageSubscriptions(in: scene)
        } catch {
            logger.error(.premium, "The store's subscriptions page failed to open: \(error)")
            throw AppError.premium(.unavailable)
        }
    }

    private func receipt(from verification: VerificationResult<Transaction>) -> PremiumReceipt? {
        guard case .verified(let transaction) = verification else {
            logger.warning(.premium, "A store transaction failed the device's verification; passed over")
            return nil
        }
        guard productIDs.contains(transaction.productID), transaction.revocationDate == nil else { return nil }
        unfinished[transaction.id] = transaction
        return PremiumReceipt(id: transaction.id,
                              productID: transaction.productID,
                              signedTransaction: verification.jwsRepresentation,
                              expires: transaction.expirationDate,
                              accountToken: transaction.appAccountToken)
    }

    /// A subscription's plan; `nil` for a product that is none. The trial is offered only while the store account
    /// may still take one.
    private static func plan(from product: Product) async -> PremiumPlan? {
        guard let subscription = product.subscription,
              let period = period(from: subscription.subscriptionPeriod) else { return nil }
        var trial: PremiumPlan.Period?
        if let offer = subscription.introductoryOffer, offer.paymentMode == .freeTrial,
           await subscription.isEligibleForIntroOffer {
            trial = Self.period(from: offer.period)
        }
        let months = period.months.map { Decimal($0) }
        return PremiumPlan(id: product.id,
                           price: product.price,
                           displayPrice: product.displayPrice,
                           monthlyDisplayPrice: months.map { (product.price / $0).formatted(product.priceFormatStyle) },
                           period: period,
                           trial: trial)
    }

    private static func period(from period: Product.SubscriptionPeriod) -> PremiumPlan.Period? {
        let unit: PremiumPlan.Period.Unit? = switch period.unit {
        case .day: .day
        case .week: .week
        case .month: .month
        case .year: .year
        @unknown default: nil
        }
        return unit.map { PremiumPlan.Period(unit: $0, count: period.value) }
    }

    private static func appError(for error: any Error, fallback: AppError) -> AppError {
        if case StoreKitError.networkError = error { return .network }
        return fallback
    }
}
