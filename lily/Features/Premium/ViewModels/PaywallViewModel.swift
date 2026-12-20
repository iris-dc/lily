import Foundation
import Observation

/// The Premium offer: the plans, which are the one page a subscription is bought on wherever the offer was asked
/// from, and after a purchase the welcome. Where the app approached the caller (`PremiumOffer.explainsPremium`)
/// a page of what Premium adds stands first; someone who asked to subscribe pays at once. The plans are read from
/// the store as the offer opens; the plan a purchase is made of is the one the page shows. A purchase the caller
/// closed changes nothing; one that waits for an approval says so; a failure reaches the popup and the page stays
/// for another try.
@Observable
final class PaywallViewModel {
    enum Page: Equatable {
        case advantages
        case plans
        case welcome
    }

    let offer: PremiumOffer
    /// What Premium adds, as the first page lists it.
    let advantages: [PremiumAdvantage]
    private(set) var page: Page
    private(set) var plans: [PremiumPlan] = []
    /// Where the read of the plans stands; `.failed` also when the store has none to sell.
    private(set) var plansPhase: LoadPhase = .waiting
    var selectedPlanID: String?
    private(set) var isBuying = false
    /// The store took the purchase and waits for someone else's approval.
    private(set) var isPending = false

    private let store: PremiumStore
    private let errorCenter: ErrorCenter
    private let logger: any Logging

    init(offer: PremiumOffer,
         store: PremiumStore,
         errorCenter: ErrorCenter,
         logger: any Logging,
         advantages: [PremiumAdvantage] = PremiumAdvantage.all) {
        self.offer = offer
        self.advantages = advantages
        // With nothing to explain, an offer that would explain opens on the plans like any other.
        page = offer.explainsPremium && !advantages.isEmpty ? .advantages : .plans
        self.store = store
        self.errorCenter = errorCenter
        self.logger = logger
    }

    var selectedPlan: PremiumPlan? {
        plans.first { $0.id == selectedPlanID }
    }

    /// The plans as the picker offers them, the shortest period first.
    var pickerPlans: [PremiumPlan] {
        plans.sorted { ($0.period.months ?? 0) < ($1.period.months ?? 0) }
    }

    /// What the plan in view saves against the dearest month on offer.
    var saving: Int? {
        guard let plan = selectedPlan else { return nil }
        return plans.compactMap { plan.saving(against: $0) }.max()
    }

    /// The member's number as the welcome names it; `nil` until the backend gave one.
    var memberNumber: String? { store.state?.memberNumberText }

    /// Whether the caller is a member, as the store knows it now.
    var isMember: Bool { store.isPremium }

    /// The caller turned out a member while the offer stood, by something else than this page's own answer.
    /// Their own purchase (a claim that landed after its answer was lost, one someone approved) ends the offer on
    /// its welcome; a member the backend already knew bought nothing here, and the offer has nothing for them.
    /// Returns whether the offer still has a page to show.
    func memberArrived() -> Bool {
        guard isMember, page != .welcome else { return true }
        guard store.boughtHere else {
            logger.info(.premium, "Premium offer from \(offer.rawValue) met a member; nothing to offer")
            return false
        }
        isPending = false
        page = .welcome
        return true
    }

    /// The plans, read once; the first on offer is the one the page opens on.
    func load() async {
        guard plansPhase == .waiting else { return }
        logger.info(.premium, "Premium offer opened from \(offer.rawValue)")
        do {
            plans = try await store.plans()
            selectedPlanID = plans.first?.id
            plansPhase = plans.isEmpty ? .failed : .arrived
            if plans.isEmpty { logger.warning(.premium, "Premium offer has no plans to show") }
        } catch {
            guard !AppError.isCancellation(error) else { return }
            plansPhase = .failed
            logger.error(.premium, "Premium offer's plans failed to load: \(error)")
        }
    }

    /// The advantages' one button: on to the plans.
    func proceed() {
        guard page == .advantages else { return }
        page = .plans
    }

    func buy() async {
        guard let plan = selectedPlan, !isBuying else { return }
        isBuying = true
        defer { isBuying = false }
        logger.info(.premium, "Purchase of \(plan.id) started from \(offer.rawValue)")
        do {
            switch try await store.buy(plan) {
            case .bought:
                isPending = false
                page = .welcome
            case .pending:
                isPending = true
            case .cancelled:
                break
            }
        } catch {
            report(error)
        }
    }

    /// "Restore purchases": a member is welcomed back; anyone else is told there was nothing.
    func restore() async {
        guard !isBuying else { return }
        isBuying = true
        defer { isBuying = false }
        do {
            try await store.restore()
            if store.isPremium {
                page = .welcome
            } else {
                logger.info(.premium, "Restore found nothing for the caller")
                errorCenter.report(AppError.premium(.nothingToRestore))
            }
        } catch {
            report(error)
        }
    }

    /// The page went away, however: said once in the log, with where it stood.
    func noteClosed() {
        logger.info(.premium, "Premium offer from \(offer.rawValue) closed on \(pageName)")
    }

    private var pageName: String {
        switch page {
        case .advantages: "advantages"
        case .plans: "plans"
        case .welcome: "welcome"
        }
    }

    private func report(_ error: any Error) {
        guard !AppError.isCancellation(error) else { return }
        errorCenter.report(error)
    }
}
