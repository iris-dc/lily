import Foundation
import Testing
@testable import lily

/// The Coaching pane's three writes: an approval, a decline and the cancel of a confirmed session, each through the
/// booking writer, whose answer takes the card's place; a refusal is shown and the list read again.
@MainActor
struct CoachingDashboardAnswerTests {
    private typealias Harness = CoachingDashboardHarness

    private let harness = Harness()
    private var repository: FakeBookingRepository { harness.repository }

    /// A tap on a card opens the session's own page on the coach's side, handed the booking as the card shows
    /// it; the card leads nowhere else, and nothing is read or written for it.
    @Test func aCardOpensItsSessionsPageAsTheCoach() {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let pages = Recorded<SessionDestination>()
        let viewModel = harness.makeViewModel(onSession: pages.record)

        viewModel.open(piotr)

        #expect(pages.values == [SessionDestination(booking: piotr, role: .coach)])
        #expect(harness.opened.values.isEmpty && repository.listedRoles.isEmpty && viewModel.busy.isEmpty)
    }

    @Test func anApprovalStandsInTheAgendaAtOnceAndCostsNoSecondRead() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        harness.seed("sara", "2026-12-10", "17:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        #expect(viewModel.canAnswer(piotr) && viewModel.canCancel(piotr))

        await viewModel.approve(piotr)

        #expect(repository.approvedIDs == ["piotr"] && harness.presentedError == nil && viewModel.busy.isEmpty)
        #expect(viewModel.agenda.requests.map(\.id) == ["sara"] && viewModel.agenda.later.map(\.id) == ["piotr"])
        #expect(harness.coaching.changes.version == 1, "the schedule and the lists behind learn of it")
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1, "the answer took the card's place: the list is not read again")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Booking piotr approved") == 1)
    }

    /// A decline cannot be taken back: nothing is sent until the coach says so.
    @Test func aDeclineAsksFirstAndThenTurnsTheRequestDown() async throws {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let session = harness.seed("mia", "2026-12-12", "10:00", approved: true)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()

        viewModel.askToDecline(session)
        #expect(viewModel.declining == nil, "only a request waiting can be declined")
        viewModel.askToDecline(piotr)
        #expect(viewModel.declining == piotr && repository.declinedIDs.isEmpty && viewModel.agenda.requests == [piotr])

        await viewModel.decline(try #require(viewModel.declining))
        #expect(repository.declinedIDs == ["piotr"] && viewModel.agenda.requests.isEmpty)
        #expect(viewModel.bookings.first?.status == .declined && viewModel.agenda.later == [session])
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Booking piotr declined") == 1)
    }

    /// Cancelling a confirmed session tells the person who booked, so it asks first; the cancel is the coach's.
    @Test func aConfirmedSessionsCancelAsksFirst() async throws {
        repository.cancellingSide = .coach
        let session = harness.seed("mia", "2026-12-12", "10:00", approved: true)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()

        viewModel.askToCancel(session)
        #expect(viewModel.cancelling == session && repository.cancelledIDs.isEmpty && viewModel.agenda.later == [session])

        await viewModel.cancel(try #require(viewModel.cancelling))
        #expect(repository.cancelledIDs == ["mia"] && viewModel.agenda.later.isEmpty && harness.presentedError == nil)
        #expect(viewModel.bookings.first?.status == .cancelled && viewModel.bookings.first?.cancelledBy == .coach)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Booking mia cancelled by the coach") == 1)
    }

    /// While a card's write is out its buttons stay as they are and every further tap on it is dropped.
    @Test func aSecondTapWhileAWriteIsOutIsDropped() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let sara = harness.seed("sara", "2026-12-10", "17:00")
        let writer = ParkedBookingWriter()
        let viewModel = harness.makeViewModel(writer: writer)
        await viewModel.loadIfStale()

        writer.holdsRequests = true
        let first = Task { await viewModel.approve(piotr) }
        await settle(until: { writer.isHolding })
        #expect(viewModel.busy == ["piotr"] && !viewModel.canAnswer(piotr) && !viewModel.canCancel(piotr))
        #expect(viewModel.canAnswer(sara), "another card is free")
        await viewModel.approve(piotr)
        await viewModel.decline(piotr)
        await viewModel.cancel(piotr)
        viewModel.askToDecline(piotr)
        #expect(writer.approvedIDs == ["piotr"] && writer.otherWrites == 0 && viewModel.declining == nil)

        writer.releaseRequests()
        await first.value
        #expect(viewModel.busy.isEmpty && viewModel.agenda.requests == [sara])
    }

    /// The request was withdrawn meanwhile: the popup says why, and the card shows the booking as it now stands.
    @Test func aRefusalIsShownAndTheListIsReadAgain() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        repository.stored["piotr"] = piotr.cancelling(by: .booker)
        repository.writeError = AppError.bookingNotPending

        await viewModel.approve(piotr)

        #expect(harness.presentedError == .bookingNotPending && viewModel.busy.isEmpty)
        #expect(repository.listedRoles.count == 2, "the list is read again")
        #expect(viewModel.agenda.requests.isEmpty && viewModel.bookings.first?.status == .cancelled)
        #expect(harness.logger.count(in: .coaches, at: .debug, mentioning: "Booking piotr was not changed") == 1)
    }

    @Test func aWriteThatFailedKeepsTheCardForAnotherTry() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        repository.writeError = AppError.bookingActionFailed
        repository.lookupError = AppError.network

        await viewModel.approve(piotr)

        #expect(harness.presentedError == .bookingActionFailed && viewModel.agenda.requests == [piotr])
        #expect(viewModel.canAnswer(piotr), "the buttons are free again")
    }

    /// Nothing that started can be answered or cancelled, whatever the list read earlier still shows.
    @Test func nothingIsAskedOrSentOnceTheStartPassed() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let session = harness.seed("mia", "2026-12-08", "19:00", approved: true)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()

        harness.clock.advance(by: 3 * .day)
        #expect(!viewModel.canAnswer(piotr) && !viewModel.canCancel(session))
        await viewModel.approve(piotr)
        await viewModel.decline(piotr)
        await viewModel.cancel(session)
        viewModel.askToDecline(piotr)
        viewModel.askToCancel(session)

        #expect(repository.approvedIDs.isEmpty && repository.declinedIDs.isEmpty && repository.cancelledIDs.isEmpty)
        #expect(viewModel.declining == nil && viewModel.cancelling == nil)
    }
}
