import Foundation
import Testing
@testable import lily

/// The offer's pages and its purchase, over the scripted store and backend.
@MainActor
struct PaywallViewModelTests {
    private let repository = FakePremiumRepository()
    private let purchaser = FakePremiumPurchaser()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let store: PremiumStore

    init() {
        errorCenter = ErrorCenter(logger: logger)
        store = PremiumStore(repository: repository, purchaser: purchaser, identity: identity, logger: logger)
    }

    private func makeViewModel(_ offer: PremiumOffer = .profile) -> PaywallViewModel {
        PaywallViewModel(offer: offer, store: store, errorCenter: errorCenter, logger: logger)
    }

    /// Someone who asked to subscribe, or to come back, pays at once: the plans are the first page.
    @Test(arguments: [PremiumOffer.profile, .lapsed])
    func anAskToSubscribeOpensOnThePlans(offer: PremiumOffer) {
        let viewModel = makeViewModel(offer)

        #expect(viewModel.page == .plans)
        viewModel.proceed()
        #expect(viewModel.page == .plans, "there is nothing to step past")
    }

    /// Where the app approached the caller, or they asked what the mark is, the page of what Premium adds
    /// stands first and its button leads to the same plans.
    @Test(arguments: [PremiumOffer.welcome, .milestone, .memberMark])
    func anOfferTheCallerDidNotAskForSaysFirstWhatPremiumAdds(offer: PremiumOffer) {
        let viewModel = makeViewModel(offer)
        #expect(viewModel.page == .advantages && viewModel.advantages == PremiumAdvantage.all)

        viewModel.proceed()

        #expect(viewModel.page == .plans)
    }

    @Test func withNothingToExplainEveryOfferOpensOnThePlans() {
        let viewModel = PaywallViewModel(offer: .welcome, store: store, errorCenter: errorCenter, logger: logger, advantages: [])

        #expect(viewModel.page == .plans)
    }

    @Test func everyAdvantageHasAMarkATitleAndALineOfItsOwn() {
        let advantages = PremiumAdvantage.all

        #expect(Set(advantages.map(\.id)).count == advantages.count)
        #expect(advantages.allSatisfy { !$0.symbol.isEmpty && !$0.title.isEmpty && !$0.body.isEmpty })
    }

    @Test func thePlansOpenOnTheFirstOnOfferAndThePickerStartsWithTheShortest() async {
        let viewModel = makeViewModel(.welcome)

        await viewModel.load()

        #expect(viewModel.plansPhase == .arrived)
        #expect(viewModel.selectedPlan == PremiumSamples.yearly)
        #expect(viewModel.pickerPlans == [PremiumSamples.monthly, PremiumSamples.yearly])
        #expect(viewModel.saving == 72)
        viewModel.selectedPlanID = PremiumSamples.monthlyID
        #expect(viewModel.selectedPlan == PremiumSamples.monthly && viewModel.saving == nil)
        #expect(logger.count(in: .premium, at: .info, mentioning: "offer opened", "welcome") == 1)
    }

    @Test func aStoreWithNothingToSellSaysSoAndNothingCanBeBought() async {
        purchaser.plansResult = .success([])
        let empty = makeViewModel()
        await empty.load()
        #expect(empty.plansPhase == .failed && empty.selectedPlan == nil)
        await empty.buy()
        #expect(purchaser.purchases.isEmpty)

        purchaser.plansResult = .failure(.premium(.unavailable))
        let failed = makeViewModel()
        await failed.load()
        #expect(failed.plansPhase == .failed)
        #expect(errorCenter.current == nil, "the page says it; no popup over a page that just opened")
    }

    @Test func aPurchaseEndsOnTheWelcomeWithTheMembersNumber() async {
        purchaser.purchaseResult = .success(.bought(PremiumSamples.receipt()))
        repository.claimResult = .success(.premium(until: PremiumSamples.later, memberNumber: 42))
        let viewModel = makeViewModel()
        await viewModel.load()

        await viewModel.buy()

        #expect(viewModel.page == .welcome && viewModel.memberNumber == "0042")
        #expect(purchaser.purchases.map(\.plan) == [PremiumSamples.yearly])
        #expect(logger.count(in: .premium, at: .info, mentioning: "Purchase of", PremiumSamples.yearlyID, "started") == 1)
    }

    @Test func aClosedStoreSheetChangesNothingAndAWaitingPurchaseSaysSo() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        await viewModel.buy()
        #expect(viewModel.page == .plans && !viewModel.isPending && errorCenter.current == nil)

        purchaser.purchaseResult = .success(.pending)
        await viewModel.buy()
        #expect(viewModel.page == .plans && viewModel.isPending)
    }

    /// A second tap while the first purchase is with the backend buys nothing more.
    @Test func aSecondTapWhileAPurchaseRunsBuysNothing() async {
        purchaser.purchaseResult = .success(.bought(PremiumSamples.receipt()))
        let viewModel = makeViewModel()
        await viewModel.load()
        repository.holdsRequests = true

        let first = Task { await viewModel.buy() }
        await settle(until: { repository.isHolding })
        #expect(viewModel.isBuying)
        await viewModel.buy()
        await viewModel.restore()
        #expect(purchaser.purchases.count == 1 && purchaser.restoreCount == 0)

        repository.releaseRequests()
        await first.value
        #expect(viewModel.page == .welcome && !viewModel.isBuying)
    }

    /// A purchase someone had to approve lands while the offer stands: it ends on its welcome, never on plans a
    /// member would buy a second time.
    @Test func aPurchaseThatLandsWhileTheOfferStandsIsWelcomed() async {
        purchaser.purchaseResult = .success(.pending)
        let viewModel = makeViewModel()
        await viewModel.load()
        await viewModel.buy()
        #expect(viewModel.isPending && viewModel.memberArrived(), "nobody arrived yet, and the page stays")
        #expect(viewModel.page == .plans)

        repository.claimResult = .success(.premium(until: PremiumSamples.later, memberNumber: 7))
        store.listen()
        purchaser.send(PremiumSamples.receipt(id: 3))
        await settle(until: { store.isPremium })

        #expect(viewModel.memberArrived())
        #expect(viewModel.page == .welcome && !viewModel.isPending && viewModel.memberNumber == "0007")
    }

    /// A member the backend already knew bought nothing here: the offer has nothing for them, and says so to
    /// whoever closes it.
    @Test func aMemberTheBackendKnewIsNotWelcomedForAPurchaseTheyNeverMade() async throws {
        let viewModel = makeViewModel()
        repository.stateResult = .success(.premium(until: PremiumSamples.later))
        try await store.load()

        #expect(!viewModel.memberArrived())
        #expect(viewModel.page == .plans)
        #expect(logger.count(in: .premium, at: .info, mentioning: "met a member") == 1)
    }

    @Test func aFailedPurchaseReachesThePopupAndThePageStays() async {
        purchaser.purchaseResult = .failure(.premium(.purchaseFailed))
        let viewModel = makeViewModel()
        await viewModel.load()

        await viewModel.buy()

        #expect(viewModel.page == .plans && !viewModel.isBuying)
        #expect(errorCenter.current?.error == .premium(.purchaseFailed))
    }

    @Test func restoringWelcomesAMemberBackAndTellsAnyoneElseThereWasNothing() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        await viewModel.restore()
        #expect(viewModel.page == .plans)
        #expect(errorCenter.current?.error == .premium(.nothingToRestore))

        purchaser.held = [PremiumSamples.receipt()]
        await viewModel.restore()
        #expect(viewModel.page == .welcome)
    }

    @Test func theCloseIsLoggedWithWhereThePageStood() {
        let viewModel = makeViewModel(.milestone)
        viewModel.noteClosed()
        viewModel.proceed()
        viewModel.noteClosed()

        #expect(logger.count(in: .premium, at: .info, mentioning: "milestone", "closed", "advantages") == 1)
        #expect(logger.count(in: .premium, at: .info, mentioning: "milestone", "closed", "plans") == 1)
    }
}

/// What the offer says about a plan is read off the plan the store gave.
struct PaywallCopyTests {
    @Test func aYearlyPlanLeadsWithWhatIsBilledAndNamesItsMonth() {
        let plan = PremiumSamples.yearly

        #expect(plan.name == "Yearly" && plan.periodNote == "a year")
        #expect(plan.breakdown == "8,33 zł a month")
        #expect(plan.trialLine == "7 days free" && plan.buyTitle == "Start free trial")
        #expect(plan.billingNote == "Then 99,99 zł a year. Cancel any time.")
    }

    @Test func aMonthlyPlanWithoutATrialSaysWhatItCharges() {
        let plan = PremiumSamples.monthly

        #expect(plan.name == "Monthly" && plan.periodNote == "a month")
        #expect(plan.breakdown == nil, "a month of a monthly plan is its price")
        #expect(plan.trialLine == nil && plan.buyTitle == "Subscribe")
        #expect(plan.billingNote == "29,99 zł a month. Cancel any time.")
    }

    @Test func aPeriodThePageHasNoWordForIsNamedByItsPrice() {
        let plan = PremiumPlan(id: "p",
                               price: 5,
                               displayPrice: "5 zł",
                               monthlyDisplayPrice: nil,
                               period: PremiumPlan.Period(unit: .week, count: 2),
                               trial: PremiumPlan.Period(unit: .month, count: 1))

        #expect(plan.name == "5 zł" && plan.periodNote == nil && plan.breakdown == nil)
        #expect(plan.trialLine == nil, "a trial counted in months names no days")
        #expect(plan.buyTitle == "Subscribe", "and a trial the page cannot size is not promised on the button")
        #expect(plan.billingNote == nil)
    }

    @Test func aMemberNumberIsDrawnWithAtLeastFourDigits() {
        #expect(PremiumState.premium(until: .now, memberNumber: 42).memberNumberText == "0042")
        #expect(PremiumState.premium(until: .now, memberNumber: 12_345).memberNumberText == "12345")
        #expect(PremiumState.none.memberNumberText == nil)
    }
}
