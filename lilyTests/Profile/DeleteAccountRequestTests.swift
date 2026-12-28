import Foundation
import Testing
@testable import lily

/// What the delete request itself may meet, and what the page then says. "Deleted" is said on the backend's word
/// alone; a session that is over is an expired session; an answer that was lost is asked for again, since a
/// replay lands in the job the first request claimed.
@MainActor
struct DeleteAccountRequestTests {
    private let session = SpyDeletionSession()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let sleep = HeldSleep()
    private let repository = FakeMeRepository()

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    private func makeModel() -> DeleteAccountViewModel {
        DeleteAccountViewModel(repository: repository,
                               session: session,
                               errorCenter: errorCenter,
                               logger: logger) { [sleep] in try await sleep.sleep(for: $0) }
    }

    /// The access token ran out behind the open page and the pool refuses a new one, or the backend takes none
    /// of them: the request is answered 401 with no word of a deletion. The account stands.
    @Test func aDeleteAnswered401WithNoEarlierAttemptIsAnExpiredSessionNotADeletion() async {
        repository.deleteError = .sessionExpired
        let viewModel = makeModel()

        await viewModel.confirmDeletion()

        #expect(!viewModel.isDeleted && !viewModel.isLocked, "nothing says the account is deleted")
        #expect(viewModel.stage == .summary)
        #expect(session.events == ["begin", "cancel", "expired"], "the flow backs out, then the session ends as expired")
        #expect(repository.deleteCallCount == 1 && repository.meCallCount == 0)
        #expect(errorCenter.current == nil, "the popup is the session's own")
        #expect(logger.count(in: .auth, at: .warning, mentioning: "Account deletion not asked") == 1)
    }

    /// The request reached the backend and the answer did not come back: the page stays locked and asks again,
    /// the replay is told the job is claimed, and the flow ends in the acknowledgment.
    @Test(arguments: [AppError.network, .accountDeletionFailed])
    func aDeleteWhoseAnswerWasLostIsSettledByAskingAgain(lost: AppError) async {
        repository.deleteErrors = [lost]
        let viewModel = makeModel()
        let flow = Task { await viewModel.confirmDeletion() }

        await settle(until: { sleep.held.count == 1 })
        #expect(viewModel.stage == .deleting && repository.deleteCallCount == 1, "locked while the outcome is unknown")
        #expect(session.events == ["begin"] && errorCenter.current == nil, "no popup and no way back yet")

        sleep.release()
        await settle(until: { repository.deleteCallCount == 2 && sleep.held.count == 1 })
        repository.meResult = .failure(.sessionExpired)
        sleep.release()
        await flow.value

        #expect(viewModel.isDeleted && session.events == ["begin"])
        #expect(errorCenter.current == nil)
        #expect(logger.count(in: .auth, at: .warning, mentioning: "request 1 left its outcome unknown") == 1)
    }

    /// The job the lost request claimed has completed by the time the replay arrives.
    @Test func aReplayAfterALostAnswerMayFindTheAccountDeletedAlready() async {
        repository.deleteErrors = [.network]
        repository.deleteAnswer = .alreadyDeleted
        let viewModel = makeModel()
        let flow = Task { await viewModel.confirmDeletion() }

        await settle(until: { sleep.held.count == 1 })
        sleep.release()
        await flow.value

        #expect(viewModel.isDeleted && repository.meCallCount == 0 && errorCenter.current == nil)
    }

    /// Nothing comes back at all: after the attempts the page unlocks with the last failure's popup.
    @Test func aDeleteThatStaysUnansweredBacksOutAfterItsAttempts() async {
        repository.deleteError = .network
        let viewModel = makeModel()
        let flow = Task { await viewModel.confirmDeletion() }

        for attempt in 1..<AppConfig.AccountDeletion.requestAttempts {
            await settle(until: { sleep.held.count == 1 })
            #expect(repository.deleteCallCount == attempt && viewModel.isLocked)
            sleep.release()
        }
        await flow.value

        #expect(repository.deleteCallCount == AppConfig.AccountDeletion.requestAttempts)
        #expect(session.events == ["begin", "cancel"])
        #expect(viewModel.stage == .summary && errorCenter.current?.error == .network)
    }

    /// A lost answer followed by a bare 401 proves no deletion either: the first request may never have left.
    @Test func aBare401AfterALostAnswerIsStillNoDeletion() async {
        repository.deleteErrors = [.network, .sessionExpired]
        let viewModel = makeModel()
        let flow = Task { await viewModel.confirmDeletion() }

        await settle(until: { sleep.held.count == 1 })
        sleep.release()
        await flow.value

        #expect(!viewModel.isDeleted && session.events == ["begin", "cancel", "expired"])
    }

    /// The page left while the flow waits between two attempts: it backs out and says nothing.
    @Test func aFlowCancelledBetweenAttemptsBacksOutQuietly() async {
        repository.deleteError = .network
        let viewModel = makeModel()
        let flow = Task { await viewModel.confirmDeletion() }

        await settle(until: { sleep.held.count == 1 })
        flow.cancel()
        await flow.value

        #expect(session.events == ["begin", "cancel"] && errorCenter.current == nil && !viewModel.isLocked)
    }

    @Test func onlyALostConnectionAndTheRoutesFallbackLeaveTheClaimUnknown() {
        let unknown = AppErrorCases.all.filter(DeletionSettle.leavesClaimUnknown)
        #expect(unknown.count == 2 && unknown.contains(.network) && unknown.contains(.accountDeletionFailed))
    }
}
