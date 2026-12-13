import Foundation
import Testing
@testable import lily

/// What a pack write leaves behind when it brings no pack to keep: a race lost twice, an outcome nobody learnt,
/// a pack that is gone, the other side's write, the read after a refusal; and what a close says of a pack the
/// backend had ended by itself. Every failure is told once.
@MainActor
struct PackWriterOutcomeTests {
    private let harness = PackHarness()
    private var writer: PackWriter { harness.writer }
    private var repository: FakePackRepository { harness.packs }
    private var store: MyPacksStore { harness.store }
    private var logger: SpyLogger { harness.logger }
    private var presentedError: AppError? { harness.errorCenter.current?.error }
    /// How often the popup was raised: every report leaves one line.
    private var reports: Int { logger.count(in: .ui, at: .info, mentioning: "Presenting error") }

    /// Once means once: a request that loses the race twice in a row was sent twice, and is then told.
    @Test func aRequestThatLosesTheRaceTwiceIsTold() async {
        repository.transientErrors = [.tryAgain, .tryAgain]
        let request = PackRequest.fixture()

        #expect(await writer.request(request) == nil)
        #expect(repository.requests == [request, request] && presentedError == .tryAgain && reports == 1)
        #expect(repository.lookups.isEmpty && store.packs(as: .booker).isEmpty && harness.changes.version == 0)
    }

    @Test func aWriteThatLosesTheRaceTwiceIsTold() async {
        let request = harness.received("p-1")
        harness.seed(request)
        repository.transientErrors = [.tryAgain, .tryAgain]

        #expect(await writer.approve(request) == nil)
        #expect(repository.writes.count == 2 && presentedError == .tryAgain && reports == 1)
        #expect(repository.lookups.isEmpty && harness.changes.version == 0)
    }

    /// The backend commits before it answers: a request whose answer was lost and whose look-up failed too may
    /// stand all the same. Nothing is kept and the failure is told once, but the change is recorded, so the
    /// caller's packs are read again and show the request that landed after all. A 5xx says as little.
    @Test func aRequestWhoseOutcomeNobodyLearntRecordsAChange() async {
        await store.loadIfStale(as: .booker)
        repository.lostAnswerError = AppError.network
        repository.lookupError = AppError.bookingsUnavailable
        let request = PackRequest.fixture()

        #expect(await writer.request(request) == nil)
        #expect(presentedError == .network && reports == 1 && store.packs(as: .booker).isEmpty)
        #expect(harness.changes.version == 1)
        await store.loadIfStale(as: .booker)
        #expect(store.packs(as: .booker).map { $0.id } == [request.clientPackId], "it shows at the next look")

        repository.writeError = AppError.bookingRequestFailed
        #expect(await writer.request(.fixture(clientPackId: "9ac4e700-0000-4000-8000-000000000009")) == nil)
        #expect(presentedError == .bookingRequestFailed && harness.changes.version == 2)
    }

    /// The day's cap is an answer: told at warning, nothing looked up, read or recorded.
    @Test func theDaysCapIsAToldRefusal() async {
        repository.writeError = AppError.rateLimited(retryAfter: 3_600)

        #expect(await writer.request(.fixture()) == nil)
        #expect(presentedError == .rateLimited(retryAfter: 3_600) && reports == 1)
        #expect(repository.lookups.isEmpty && repository.listedRoles.isEmpty && harness.changes.version == 0)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Create failed for pack") == 1)
        #expect(logger.messages(in: .coaches, at: .error).isEmpty)
    }

    /// The read after a reused id or the cap is quiet: when it fails, the refusal keeps the popup, and the
    /// failure is told by the next look at the caller's packs.
    @Test func aFailedReadAfterARefusalLeavesTheRefusalOnThePopup() async {
        repository.writeError = AppError.tooManyPackRequests
        repository.listError = AppError.network

        #expect(await writer.request(.fixture()) == nil)
        #expect(presentedError == .tooManyPackRequests && reports == 1 && repository.listedRoles == [.booker])
        #expect(store.loadFailed(as: .booker))

        await store.loadIfStale(as: .booker)
        #expect(presentedError == .network && reports == 2, "told where the packs are shown")
    }

    /// A pack the backend no longer has: told once, with nothing to read back or keep, and the lists are told
    /// to read again, so its row goes instead of earning the same refusal at every tap.
    @Test func aPackThatIsGoneIsToldAndTheListsReadAgain() async {
        let request = harness.received("p-1")
        harness.seed(request)
        await store.loadIfStale(as: .coach)
        repository.stored["p-1"] = nil

        #expect(await writer.close(request) == nil)
        #expect(presentedError == .packNotFound && reports == 1 && repository.lookups.isEmpty)
        #expect(store.packs(as: .coach) == [request] && harness.changes.version == 1, "nothing to keep: the lists are told")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Closing pack p-1 failed") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack p-1 is gone") == 1)

        await store.loadIfStale(as: .coach)
        #expect(store.packs(as: .coach).isEmpty && repository.listedRoles == [.coach, .coach])
    }

    /// The other side's write is told in the pack's own words and is no news of the pack: nothing is read
    /// back, kept or recorded.
    @Test func theOtherSidesWriteIsToldAndChangesNothing() async {
        let request = harness.received("p-1")
        harness.seed(request)
        await store.loadIfStale(as: .coach)
        repository.writeError = AppError.notYourPack

        #expect(await writer.cancel(request) == nil)
        #expect(presentedError == .notYourPack && reports == 1 && repository.lookups.isEmpty)
        #expect(store.packs(as: .coach) == [request] && harness.changes.version == 0)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Withdrawing pack p-1 failed") == 1)
        await store.loadIfStale(as: .coach)
        #expect(repository.listedRoles == [.coach])
    }

    /// A pack the backend ended by itself, every session of it having taken place, answers a close with the
    /// pack as it stands, closed by nobody: kept, and logged as that, never as the caller's close.
    @Test func aPackThatHadEndedByItselfIsNotLoggedAsClosedByTheCaller() async throws {
        let running = SessionPack.active(id: "p-1", used: 5)
        let finished = running.finishing(at: running.createdAt + .day)
        harness.seed(finished)

        let closed = try #require(await writer.close(running))
        #expect(closed == finished && closed.closedBy == nil && store.pack(id: "p-1") == finished)
        #expect(presentedError == nil && repository.writes == ["close coach-1/p-1"])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack p-1", "ended already") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "closed by") == 0)
    }
}
