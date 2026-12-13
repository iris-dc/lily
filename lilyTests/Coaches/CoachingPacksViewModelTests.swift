import Foundation
import Testing
@testable import lily

/// The packs on the Coaching pane: the requests to answer and the packs clients hold, read off the coach's side
/// of the caller's packs, and the three writes on them through the pack writer, whose answer the store takes, so
/// a row leaves the moment its write landed. What a refused write leaves: `CoachingPacksRefusalTests`.
@MainActor
struct CoachingPacksViewModelTests {
    private typealias Harness = CoachingPacksHarness

    private let harness = Harness()
    private var repository: FakePackRepository { harness.repository }
    private var coachID: String { TestFixtures.user.id }

    @Test func thePaneReadsTheCoachsSideOfTheStoreAndLaysItOut() async {
        harness.seed("piotr", from: "Piotr", hoursAgo: 4)
        harness.seed("sara", from: "Sara")
        harness.seed("mia", from: "Mia", hoursAgo: 30, used: 1)
        let viewModel = harness.makeViewModel()
        #expect(viewModel.layout.requests.isEmpty && viewModel.layout.held.isEmpty && !viewModel.hasAnswered, "nothing read yet")

        await viewModel.loadIfStale()

        #expect(repository.listedRoles == [.coach], "the coach's side alone")
        #expect(viewModel.layout.requests.map(\.id) == ["piotr", "sara"] && viewModel.layout.toAnswerCount == 2)
        #expect(viewModel.layout.held.map(\.id) == ["mia"] && viewModel.layout.held.first?.left == "4 of 5 left")
        #expect(viewModel.hasAnswered && harness.presentedError == nil)
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1, "fresh: nothing is asked again")
        await viewModel.reload()
        #expect(repository.listedRoles == [.coach, .coach], "pull-to-refresh always reads")
    }

    /// A side that could not be read has answered too: the pane then stops waiting for it, and counts nothing.
    @Test func aFailedReadIsReportedByTheStoreAndCountsNothing() async {
        harness.seed("piotr", from: "Piotr")
        repository.listError = AppError.bookingsUnavailable
        let viewModel = harness.makeViewModel()

        let read = await viewModel.loadIfStale()

        #expect(!read && viewModel.hasAnswered && viewModel.layout.toAnswerCount == 0 && viewModel.layout.held.isEmpty)
        #expect(harness.presentedError == .bookingsUnavailable && harness.reports == 1)
    }

    /// Beside the pane's bookings the side is read quietly: a failure is answered, not told, and the pane's next
    /// read that is not quiet tells it once, with nothing asked again inside the cooldown.
    @Test func aQuietReadAnswersItsFailureAndLeavesTheTellingToTheNextThatIsNot() async {
        repository.listError = AppError.network
        let viewModel = harness.makeViewModel()

        let quiet = await viewModel.loadIfStale(quietly: true)
        #expect(!quiet && viewModel.hasAnswered && harness.reports == 0)

        let told = await viewModel.loadIfStale()
        #expect(!told && harness.presentedError == .network && harness.reports == 1 && repository.listedRoles.count == 1)
        let again = await viewModel.reload(quietly: true)
        #expect(!again && harness.reports == 1 && repository.listedRoles.count == 2, "a reload always asks")

        repository.listError = nil
        let answered = await viewModel.reload(quietly: true)
        #expect(answered && harness.reports == 1 && viewModel.layout.requests.isEmpty)
    }

    @Test func anApprovalLeavesToAnswerAtOnceAndStandsUnderPacksWithoutASecondRead() async throws {
        let piotr = harness.seed("piotr", from: "Piotr")
        harness.seed("sara", from: "Sara", hoursAgo: 2)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        #expect(viewModel.canAnswer(piotr) && !viewModel.canClose(piotr))

        let landed = await viewModel.approve(piotr)

        #expect(landed && repository.writes == ["approve \(coachID)/piotr"] && harness.presentedError == nil)
        #expect(viewModel.layout.requests.map(\.id) == ["sara"] && viewModel.layout.toAnswerCount == 1 && viewModel.busy.isEmpty)
        let held = try #require(viewModel.layout.held.first)
        #expect(held.id == "piotr" && held.pack.status == .active && held.left == "5 of 5 left")
        #expect(repository.listedRoles.count == 1 && repository.lookups.isEmpty, "the answer took the row's place")
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1, "and the store is current for its own write")
        #expect(harness.packs.changes.version == 1, "the lists and pages behind learn of it")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack piotr approved") == 1)
    }

    /// A decline cannot be taken back: nothing is sent until the coach says so.
    @Test func aDeclineAsksFirstAndThenTurnsTheRequestDown() async throws {
        let piotr = harness.seed("piotr", from: "Piotr")
        let mia = harness.seed("mia", from: "Mia", hoursAgo: 30, used: 1)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()

        viewModel.askToDecline(mia)
        #expect(viewModel.declining == nil, "only a request that waits can be declined")
        viewModel.askToDecline(piotr)
        #expect(viewModel.declining == piotr && repository.writes.isEmpty && viewModel.layout.requests.map(\.id) == ["piotr"])

        let landed = await viewModel.decline(try #require(viewModel.declining))

        #expect(landed && repository.writes == ["decline \(coachID)/piotr"] && viewModel.layout.requests.isEmpty)
        #expect(harness.store.pack(id: "piotr")?.status == .declined && viewModel.layout.held.map(\.id) == ["mia"])
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack piotr declined") == 1)
    }

    /// Closing ends the pack for both sides, so it asks first; the close is the coach's, and the pack leaves
    /// "Packs" at once.
    @Test func aCloseAsksFirstAndThenEndsThePack() async throws {
        repository.closingSide = .coach
        let piotr = harness.seed("piotr", from: "Piotr")
        let mia = harness.seed("mia", from: "Mia", hoursAgo: 30, used: 1)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        #expect(viewModel.canClose(mia) && !viewModel.canAnswer(mia))

        viewModel.askToClose(piotr)
        #expect(viewModel.closing == nil, "only an approved pack can be closed")
        viewModel.askToClose(mia)
        #expect(viewModel.closing == mia && repository.writes.isEmpty && viewModel.layout.held.map(\.id) == ["mia"])

        let landed = await viewModel.close(try #require(viewModel.closing))

        #expect(landed && repository.writes == ["close \(coachID)/mia"] && viewModel.layout.held.isEmpty)
        let closed = harness.store.pack(id: "mia")
        #expect(closed?.status == .closed && closed?.closedBy == .coach && harness.presentedError == nil)
        #expect(viewModel.layout.requests.map(\.id) == ["piotr"], "the request beside it still waits")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack mia closed by the coach") == 1)
    }

    /// While a row's write is out its buttons stay as they are and every further tap on it is dropped.
    @Test func aSecondTapWhileAWriteIsOutIsDropped() async {
        let piotr = harness.seed("piotr", from: "Piotr")
        let sara = harness.seed("sara", from: "Sara", hoursAgo: 2)
        let writer = ParkedPackWriter()
        let viewModel = harness.makeViewModel(writer: writer)
        await viewModel.loadIfStale()

        writer.holdsRequests = true
        let first = Task { await viewModel.approve(piotr) }
        await settle(until: { writer.isHolding })
        #expect(viewModel.busy == ["piotr"] && !viewModel.canAnswer(piotr))
        #expect(viewModel.canAnswer(sara), "another row is free")
        let second = await viewModel.approve(piotr)
        let declined = await viewModel.decline(piotr)
        viewModel.askToDecline(piotr)
        #expect(!second && !declined && viewModel.declining == nil)
        #expect(writer.approvedIDs == ["piotr"] && writer.otherWrites == 0)

        writer.releaseRequests()
        let landed = await first.value
        #expect(landed && viewModel.busy.isEmpty && viewModel.canAnswer(sara))
    }

    /// The same while a close is out: the question is not raised again and nothing further is sent.
    @Test func aSecondTapWhileACloseIsOutIsDropped() async {
        let mia = harness.seed("mia", from: "Mia", hoursAgo: 30, used: 1)
        let felix = harness.seed("felix", from: "Felix", hoursAgo: 40, used: 2)
        let writer = ParkedPackWriter()
        let viewModel = harness.makeViewModel(writer: writer)
        await viewModel.loadIfStale()
        viewModel.askToClose(mia)
        #expect(viewModel.closing == mia)
        // The question clears its pack as it is answered; the close it leads to is then out.
        viewModel.closing = nil

        writer.holdsRequests = true
        let first = Task { await viewModel.close(mia) }
        await settle(until: { writer.isHolding })
        #expect(viewModel.busy == ["mia"] && !viewModel.canClose(mia))
        #expect(viewModel.canClose(felix), "another pack is free")
        viewModel.askToClose(mia)
        let second = await viewModel.close(mia)
        #expect(!second && viewModel.closing == nil, "neither a second close nor a second question")
        #expect(writer.closedIDs == ["mia"] && writer.approvedIDs.isEmpty && writer.otherWrites == 0)

        writer.releaseRequests()
        let landed = await first.value
        #expect(landed && viewModel.busy.isEmpty && viewModel.canClose(felix))
    }

    /// A tap that reaches a row on its way out sends nothing: the pack is judged as the store holds it now.
    @Test func aRowThatIsNoLongerToAnswerSendsNothing() async {
        let piotr = harness.seed("piotr", from: "Piotr")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        #expect(await viewModel.approve(piotr))

        let again = await viewModel.approve(piotr)
        let declined = await viewModel.decline(piotr)
        viewModel.askToDecline(piotr)

        #expect(!again && !declined && viewModel.declining == nil)
        #expect(repository.writes.count == 1, "the approval alone")
        let stranger = SessionPack.fixture(id: "unknown", coach: Harness.own, bookerId: "u-x", bookerName: "X")
        #expect(!viewModel.canAnswer(stranger) && !viewModel.canClose(stranger), "a pack the store does not hold")
    }

    /// A guest has no packs: nothing is asked and nothing counted.
    @Test func aGuestIsAskedNothing() async {
        harness.seed("piotr", from: "Piotr")
        harness.packs.identity.currentUserID = nil
        let viewModel = harness.makeViewModel()

        await viewModel.loadIfStale()
        await viewModel.reload()

        #expect(repository.listedRoles.isEmpty && viewModel.layout.toAnswerCount == 0 && !viewModel.hasAnswered)
    }
}
