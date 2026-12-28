import Foundation
import Testing
@testable import lily

/// The locked wait asks about the deletion less and less often: a job that runs long, or never ends, costs two
/// reads a minute for as long as the page is up, not thirty.
@MainActor
struct DeleteAccountPollPaceTests {
    private let session = SpyDeletionSession()
    private let logger = SpyLogger()
    private let sleep = HeldSleep()

    @Test func theWaitDoublesUpToItsCap() {
        let waits = (0...7).map(AppConfig.AccountDeletion.pollWait(after:))

        #expect(waits == [2, 4, 8, 16, 30, 30, 30, 30].map { Duration.seconds($0) })
        #expect(AppConfig.AccountDeletion.pollWait(after: -1) == AppConfig.AccountDeletion.pollInterval)
        #expect(AppConfig.AccountDeletion.pollWait(after: 10_000) == AppConfig.AccountDeletion.maxPollInterval)
    }

    /// A job that is still running after six reads: each read came after a longer wait than the one before, and
    /// the landing is still found.
    @Test func aJobThatRunsLongIsAskedAboutLessOften() async {
        let repository = FakeMeRepository()
        let viewModel = DeleteAccountViewModel(repository: repository,
                                               session: session,
                                               errorCenter: ErrorCenter(logger: logger),
                                               logger: logger) { [sleep] in try await sleep.sleep(for: $0) }
        let flow = Task { await viewModel.confirmDeletion() }

        for read in 1...6 {
            await settle(until: { sleep.requested.count == read && sleep.held.count == 1 })
            sleep.release()
        }
        await settle(until: { sleep.requested.count == 7 && sleep.held.count == 1 })
        #expect(sleep.requested == [2, 4, 8, 16, 30, 30, 30].map { Duration.seconds($0) })
        #expect(viewModel.isDeleting && !viewModel.isDeleted)

        repository.meResult = .failure(.sessionExpired)
        sleep.release()
        await flow.value
        #expect(viewModel.isDeleted)
    }
}
