import Foundation
import Testing
@testable import lily

/// The pack writes as every screen makes them, run as the booking writes are: the app's write patterns, the key
/// events in the log, the caller's packs and the change counter kept in step.
@MainActor
struct PackWriterTests {
    private let harness = PackHarness()
    private var writer: PackWriter { harness.writer }
    private var repository: FakePackRepository { harness.packs }
    private var store: MyPacksStore { harness.store }
    private var logger: SpyLogger { harness.logger }
    private var presentedError: AppError? { harness.errorCenter.current?.error }
    /// How often the popup was raised: every report leaves one line.
    private var reports: Int { logger.count(in: .ui, at: .info, mentioning: "Presenting error") }
    private var caller: String { TestFixtures.user.id }

    @Test func aRequestLandsInTheCallersPacksAndIsLogged() async throws {
        let request = PackRequest.fixture()
        let pack = try #require(await writer.request(request))

        #expect(pack.id == request.clientPackId && pack.status == .pending && repository.requests == [request])
        #expect(store.packs(as: .booker) == [pack] && store.packs(as: .coach).isEmpty)
        #expect(harness.changes.version == 1 && presentedError == nil)
        let created = logger.messages(in: .coaches, at: .info).mentioning("Pack created", pack.id)
        #expect(created.count == 1 && created.mentioning("coach-1", pack.offer.id, "5 sessions").count == 1, "ids only")
    }

    /// A lost race is repeated once under the same id.
    @Test func aRequestThatLostARaceIsSentAgainOnce() async {
        repository.transientErrors = [.tryAgain]
        let request = PackRequest.fixture()

        #expect(await writer.request(request) != nil)
        #expect(repository.requests == [request, request] && presentedError == nil)
    }

    /// The backend commits before it answers: after a lost answer the pack is looked up under its coach and its
    /// id, and one that is there and the caller's is the answer, with no popup.
    @Test func aRequestWhoseAnswerWasLostIsLookedUp() async throws {
        repository.lostAnswerError = AppError.network
        let request = PackRequest.fixture()

        let pack = try #require(await writer.request(request))
        #expect(repository.lookups == ["coach-1/\(request.clientPackId)"] && store.packs(as: .booker) == [pack])
        #expect(presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "landed", request.clientPackId) == 1)

        repository.writeError = AppError.bookingRequestFailed
        let lost = PackRequest.fixture(clientPackId: "9ac4e700-0000-4000-8000-000000000009")
        #expect(await writer.request(lost) == nil, "nothing under that id: it did not land")
        #expect(presentedError == .bookingRequestFailed && store.packs(as: .booker).count == 1)
        #expect(repository.lookups.count == 2)
    }

    /// A pack under that id that someone else asked for is not the caller's: the failure stands, told once.
    @Test func anotherPersonsPackUnderTheIdIsNotOurs() async {
        let request = PackRequest.fixture()
        harness.seed(.fixture(id: request.clientPackId, bookerId: "u-piotr"))
        repository.writeError = AppError.network

        #expect(await writer.request(request) == nil)
        #expect(presentedError == .network && reports == 1 && store.packs(as: .booker).isEmpty)
    }

    /// A pack the offer no longer lists is reported as a state the screen shows, and the coach's page behind is
    /// told to reload; nothing is looked up.
    @Test func aPackTheOfferNoLongerListsIsReportedAndInvalidatesTheCoach() async {
        for refusal in [AppError.offerChanged, .offerNotFound, .coachNotFound] {
            repository.writeError = refusal
            #expect(await writer.request(.fixture()) == nil)
            #expect(presentedError == refusal, "\(refusal)")
        }
        #expect(harness.changes.version == 3 && repository.lookups.isEmpty && repository.listedRoles.isEmpty)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Create failed for pack") == 3)
        #expect(logger.messages(in: .coaches, at: .error).isEmpty)
    }

    /// The id was sent before with other details, or as many requests wait as may: the caller is told, and
    /// their packs are read again so the screen shows what stands.
    @Test func aReusedIdAndTheCapAreReportedAndThePacksAreReadAgain() async {
        harness.seed(.fixture())
        for refusal in [AppError.packIDReused, .tooManyPackRequests] {
            repository.writeError = refusal
            #expect(await writer.request(.fixture(pack: .fixture(sessions: 10, euros: 400))) == nil)
            #expect(presentedError == refusal, "\(refusal)")
        }
        #expect(repository.listedRoles == [.booker, .booker] && store.packs(as: .booker).count == 1)
        #expect(harness.changes.version == 0 && reports == 2 && logger.messages(in: .coaches, at: .error).isEmpty)
    }

    @Test func aGuestWritesNothing() async {
        harness.identity.currentUserID = nil
        let pack = SessionPack.fixture()
        harness.seed(pack)

        #expect(await writer.request(.fixture()) == nil)
        #expect(await writer.approve(pack) == nil)
        #expect(await writer.decline(pack) == nil)
        #expect(await writer.cancel(pack) == nil)
        #expect(await writer.close(pack) == nil)
        #expect(repository.requests.isEmpty && repository.writes.isEmpty && presentedError == nil)
    }

    /// The coach's answers: the pack as answered takes its place among the packs asked of them, and the event
    /// is logged with the pack's id alone.
    @Test func theCoachApprovesOneRequestAndDeclinesAnother() async throws {
        let (first, second) = (harness.received("p-1"), harness.received("p-2"))
        harness.seed(first, second)
        await store.reload(as: .coach)

        let approved = try #require(await writer.approve(first))
        let declined = try #require(await writer.decline(second))

        #expect(approved.status == .active && approved.answeredAt != nil && declined.status == .declined)
        #expect(repository.writes == ["approve \(caller)/p-1", "decline \(caller)/p-2"])
        #expect(Set(store.packs(as: .coach)) == [approved, declined] && store.packs(as: .booker).isEmpty)
        #expect(harness.changes.version == 2 && presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack p-1 approved") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack p-2 declined") == 1)
    }

    /// The person who asked takes a request back, and closes a pack the coach approved; the log says who closed.
    @Test func theAskerWithdrawsARequestAndClosesAPack() async throws {
        let (request, running) = (SessionPack.fixture(id: "p-1"), SessionPack.active(id: "p-2", used: 2))
        harness.seed(request, running)

        let withdrawn = try #require(await writer.cancel(request))
        let closed = try #require(await writer.close(running))

        #expect(withdrawn.status == .cancelled && closed.status == .closed && closed.closedBy == .booker && closed.used == 2)
        #expect(repository.writes == ["cancel coach-1/p-1", "close coach-1/p-2"])
        #expect(Set(store.packs(as: .booker)) == [withdrawn, closed] && harness.changes.version == 2)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack p-1 withdrawn") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack p-2 closed by the booker") == 1)
    }

    @Test func theCoachClosesAPackToo() async throws {
        let running = harness.received("p-1").approving(at: .now)
        harness.seed(running)
        repository.closingSide = .coach

        let closed = try #require(await writer.close(running))
        #expect(closed.closedBy == .coach && store.packs(as: .coach) == [closed])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack p-1 closed by the coach") == 1)
    }

    /// A lost race is repeated once; the second answer is the write's.
    @Test func aWriteThatLostARaceIsRepeatedOnce() async {
        let request = harness.received("p-1")
        harness.seed(request)
        repository.transientErrors = [.tryAgain]

        #expect(await writer.approve(request)?.status == .active)
        #expect(repository.writes.count == 2 && presentedError == nil)
    }

    /// The backend commits before it answers: the pack read back decides whether the write landed, and what it
    /// reads is shown either way.
    @Test func aLostAnswerIsSettledByThePackReadBack() async throws {
        let request = harness.received("p-1")
        harness.seed(request)
        repository.lostAnswerError = AppError.network

        let approved = try #require(await writer.approve(request))
        #expect(approved.status == .active && repository.lookups == ["\(caller)/p-1"] && presentedError == nil)
        #expect(store.packs(as: .coach) == [approved] && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Approving pack p-1", "landed") == 1)

        let other = harness.received("p-2")
        harness.seed(other)
        repository.writeError = AppError.packActionFailed
        #expect(await writer.decline(other) == nil, "read back still waiting: it did not land")
        #expect(presentedError == .packActionFailed && reports == 1 && repository.lookups.count == 2)
        #expect(store.packs(as: .coach).contains(other), "what was read back is shown")
        #expect(harness.changes.version == 2, "each pack read back was kept, and told to the screens behind, once")
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Declining pack p-2 failed") == 1)
    }

    /// A read-back that fails leaves the failure standing and keeps nothing.
    @Test func aReadBackThatFailsKeepsTheFailure() async {
        let request = harness.received("p-1")
        harness.seed(request)
        repository.writeError = AppError.network
        repository.lookupError = AppError.bookingsUnavailable

        #expect(await writer.approve(request) == nil)
        #expect(presentedError == .network && store.packs(as: .coach).isEmpty && harness.changes.version == 0)
    }

    /// A refusal that says the screen was stale is reported at warning, and the pack is read back so the screen
    /// shows how it stands; the backend's word that nothing changed is never read as landed.
    @Test func aRefusalAStaleScreenEarnedIsReadBackAndShown() async {
        let seen = harness.received("p-1")
        let stands = seen.declining(at: .now)
        harness.seed(stands)

        for refusal in [AppError.packNotPending, .packNotActive] {
            repository.writeError = refusal
            #expect(await writer.approve(seen) == nil)
            #expect(presentedError == refusal, "\(refusal)")
        }
        #expect(repository.lookups == ["\(caller)/p-1", "\(caller)/p-1"] && store.packs(as: .coach) == [stands])
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Approving pack p-1 failed") == 2)
        #expect(logger.messages(in: .coaches, at: .error).isEmpty)
    }

    /// What `WriteGate` and `CreateFlow` log at warning: the refusals a pack's own state or the caller's standing
    /// earns, never a fault.
    @Test func packRefusalsAreExpectedAndFaultsAreNot() {
        for refusal in [AppError.packNotPending, .packNotActive] {
            #expect(refusal.isPackRefusal && refusal.saysThePackMoved, "\(refusal)")
        }
        for refusal in [AppError.packNotFound, .notYourPack, .packIDReused, .tooManyPackRequests, .cannotBookSelf,
                        .offerChanged, .offerNotFound, .coachNotFound, .rateLimited(retryAfter: nil)] {
            #expect(refusal.isPackRefusal && !refusal.saysThePackMoved, "\(refusal)")
        }
        for fault in [AppError.network, .packActionFailed, .bookingRequestFailed, .bookingsUnavailable, .notYourBooking,
                      .unknown] {
            #expect(!fault.isPackRefusal, "\(fault)")
        }
    }
}
