import Foundation
import Testing
@testable import lily

/// The delete page and the subscription that outlives the account: the page reads it itself, says what it
/// knows, and leads to the store's page.
@MainActor
struct DeleteAccountSubscriptionTests {
    @MainActor
    private final class FakeBilling: SubscriptionBillingReading {
        var billing = SubscriptionBilling.unknown
        var afterRead = SubscriptionBilling.subscribed
        var manageError: AppError?
        private(set) var readCount = 0
        private(set) var manageCount = 0

        func readBilling() async {
            readCount += 1
            billing = afterRead
        }

        func manage() async throws {
            manageCount += 1
            if let manageError { throw manageError }
        }
    }

    private let billing = FakeBilling()
    private let repository = FakeMeRepository()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    private func makeModel(subscription: (any SubscriptionBillingReading)?) -> DeleteAccountViewModel {
        DeleteAccountViewModel(repository: repository,
                               session: SpyDeletionSession(),
                               subscription: subscription,
                               errorCenter: errorCenter,
                               logger: logger)
    }

    @Test func thePageWarnsBeforeAnyoneReadTheStateAndReadsItItself() async {
        let viewModel = makeModel(subscription: billing)
        #expect(viewModel.subscriptionWarning == .unknown, "unread is not no member")

        await viewModel.prepare()

        #expect(billing.readCount == 1 && viewModel.subscriptionWarning == .subscribed)
        #expect(viewModel.plan != nil, "the preview loads beside it")
    }

    @Test func aCallerKnownToHaveNoSubscriptionGetsNoWarning() async {
        billing.afterRead = .none
        let viewModel = makeModel(subscription: billing)

        await viewModel.prepare()

        #expect(viewModel.subscriptionWarning == .none)
    }

    /// The warning does not wait for the preview, nor the preview for it.
    @Test func aPreviewThatFailsLeavesTheWarningStanding() async {
        repository.deletionPlanResult = .failure(.deletionPlanUnavailable)
        let viewModel = makeModel(subscription: billing)

        await viewModel.prepare()

        #expect(viewModel.plan == nil && viewModel.subscriptionWarning == .subscribed)
    }

    @Test func aBuildWithoutPremiumWarnsOfNothing() async {
        let viewModel = makeModel(subscription: nil)

        await viewModel.prepare()
        await viewModel.manageSubscription()

        #expect(viewModel.subscriptionWarning == .none && errorCenter.current == nil)
    }

    @Test func theStoresPageIsRaisedAndOneThatCannotOpenIsSaid() async {
        let viewModel = makeModel(subscription: billing)

        await viewModel.manageSubscription()
        #expect(billing.manageCount == 1 && errorCenter.current == nil)

        billing.manageError = .premium(.unavailable)
        await viewModel.manageSubscription()
        #expect(errorCenter.current?.error == .premium(.unavailable))
    }

    /// Past the confirm nothing is read: the session is the flow's, and its tokens are refused on purpose.
    @Test func nothingIsReadOncePastTheConfirm() async {
        repository.deleteAnswer = .alreadyDeleted
        let viewModel = makeModel(subscription: billing)
        await viewModel.confirmDeletion()

        await viewModel.prepare()

        #expect(billing.readCount == 0)
    }
}
