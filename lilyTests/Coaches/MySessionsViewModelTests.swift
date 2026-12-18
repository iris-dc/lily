import SwiftUI
import Testing
@testable import lily

/// My sessions: the store's bookings as an agenda, the cancel of a request and of a confirmed session, each of
/// which asks first, and where a card leads: the session's own page and the conversation with its coach,
/// through the real session messenger over a scripted starter.
@MainActor
struct MySessionsViewModelTests {
    /// The fixture session's start, an hour long; the clock stands a day before it.
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private let harness = CoachHarness()
    private let clock = DateClock(start - .day)
    private let conversations = FakeConversationStarter()
    private let navigation = AppNavigation()
    private var repository: FakeBookingRepository { harness.bookings }
    private var presentedError: AppError? { harness.errorCenter.current?.error }

    private func makeViewModel() -> MySessionsViewModel {
        let messenger = SessionMessenger(conversations: conversations, logger: harness.logger, chatIsOn: true)
        let places = ShellPlaceKeeper(identity: harness.identity, navigation: navigation, logger: harness.logger)
        return MySessionsViewModel(store: harness.myBookings,
                                   writer: harness.writer,
                                   words: harness.words,
                                   logger: harness.logger,
                                   now: { [clock] in clock.now },
                                   routes: MySessionsViewModel.Routes(messaging: messenger,
                                                                      places: places,
                                                                      navigation: navigation))
    }

    @discardableResult
    private func seed(_ id: String, approved: Bool = false, startsIn offset: TimeInterval = 0) -> Booking {
        let request = Booking.fixture(id: id, startsAt: Self.start + offset)
        let booking = approved ? request.approving(at: Self.start - 2 * .day) : request
        repository.stored[id] = booking
        return booking
    }

    @Test func theListIsAwaitedUntilTheStoreAnswersAndAnEmptyAnswerIsEmpty() async {
        let viewModel = makeViewModel()
        #expect(viewModel.state == .loading && viewModel.agenda.isEmpty)

        await viewModel.reload()
        #expect(viewModel.state == .empty && repository.listedRoles == [.booker])

        repository.listError = AppError.bookingsUnavailable
        await viewModel.reload()
        #expect(viewModel.state == .failed && presentedError == .bookingsUnavailable)
    }

    @Test func theStoresBookingsAreLaidOutAsTheAgenda() async {
        let waiting = seed("waiting")
        let confirmed = seed("confirmed", approved: true, startsIn: .hour)
        let finished = seed("finished", approved: true, startsIn: -3 * .day)
        let viewModel = makeViewModel()

        await viewModel.reload()

        #expect(viewModel.state == .content && viewModel.moment == clock.now)
        #expect(viewModel.agenda.waiting == [waiting] && viewModel.agenda.upcoming == [confirmed])
        #expect(viewModel.agenda.past == [finished])
        #expect(viewModel.agenda.next == confirmed, "the confirmed session ahead stands first, and under Upcoming too")
        clock.advance(by: 2 * .day)
        #expect(viewModel.agenda.waiting.isEmpty && viewModel.agenda.upcoming.isEmpty, "the agenda is judged by the clock")
        #expect(viewModel.agenda.next == nil)
        #expect(viewModel.agenda.past.map(\.id) == ["confirmed", "waiting", "finished"])
    }

    /// A new time the coach proposed is the agenda's to answer and stays under Upcoming. Answered on the
    /// session's page, it is nothing to answer any more: the store takes the booking in place, with no read.
    @Test func aNewTimeToAnswerStandsFirstUntilItIsAnswered() async throws {
        repository.stored["session"] = seed("session", approved: true).proposed(by: .coach)
        seed("plain", approved: true, startsIn: .hour)
        let viewModel = makeViewModel()
        await viewModel.reload()
        let moving = try #require(viewModel.agenda.toAnswer.first)
        #expect(viewModel.agenda.toAnswer.map(\.id) == ["session"] && viewModel.agenda.upcoming.map(\.id) == ["session", "plain"])
        #expect(viewModel.agenda.next == moving, "the next session is the next one, proposal or none")

        let kept = await harness.writer.declineProposal(moving)

        #expect(kept != nil && kept?.proposal == nil && viewModel.agenda.toAnswer.isEmpty)
        #expect(viewModel.agenda.upcoming.map(\.id) == ["session", "plain"] && presentedError == nil)
        #expect(repository.listedRoles.count == 1, "the answer is put in place; the list is not read again")
    }

    /// A request the coach has not answered asks first too: the tap on its card's button sends nothing. On the
    /// caller's word it is withdrawn, and the answer moves the row to the ones called off.
    @Test func aRequestAsksBeforeItIsWithdrawn() async throws {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()

        viewModel.askToCancel(request)
        #expect(viewModel.confirmation == request && repository.cancelledIDs.isEmpty, "nothing is sent at the tap")
        #expect(viewModel.agenda.waiting == [request])

        await viewModel.cancel(try #require(viewModel.confirmation))
        #expect(repository.cancelledIDs == ["request"])
        #expect(viewModel.agenda.waiting.isEmpty && viewModel.agenda.calledOff.first?.status == .cancelled)
        #expect(viewModel.cancelling.isEmpty && presentedError == nil)
        #expect(repository.listedRoles.count == 1, "the answer is put in place; the list is not read again")
    }

    /// The question names what it is about: a request by "request", a confirmed session by "session", in the
    /// title and in both answers; a yes means the same for both.
    @Test func theQuestionIsWordedForARequestAndForASession() {
        let request = SessionCancelQuestion(for: seed("request"))
        let session = SessionCancelQuestion(for: seed("session", approved: true))

        #expect(request.title.contains("request") && !request.title.contains("session"))
        #expect(request.confirmTitle.contains("request") && request.keepTitle.contains("request"))
        #expect(session.title.contains("session") && !session.title.contains("request"))
        #expect(session.confirmTitle.contains("session") && session.keepTitle.contains("session"))
        #expect(request.confirmTitle != request.keepTitle && session.confirmTitle != session.keepTitle)
        #expect(request.message == session.message && request.message.contains("free again"))
    }

    /// A confirmed session asks first: nothing is sent until the caller says so.
    @Test func aConfirmedSessionAsksBeforeItIsCancelled() async throws {
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        await viewModel.reload()

        viewModel.askToCancel(session)
        #expect(viewModel.confirmation == session && repository.cancelledIDs.isEmpty)
        #expect(viewModel.agenda.upcoming == [session])

        await viewModel.cancel(try #require(viewModel.confirmation))
        #expect(repository.cancelledIDs == ["session"] && viewModel.agenda.upcoming.isEmpty)
        #expect(viewModel.agenda.calledOff.first?.cancelledBy == .booker)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Booking session cancelled by the booker") == 1)
    }

    /// A refused cancel is the popup's to tell; the row stays as the store has it.
    @Test func aCancelThatFailsKeepsTheRowAndIsReported() async {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        repository.writeError = AppError.bookingActionFailed
        repository.lookupError = AppError.network

        viewModel.askToCancel(request)
        await viewModel.cancel(request)

        #expect(presentedError == .bookingActionFailed && viewModel.agenda.waiting == [request])
        #expect(viewModel.cancelling.isEmpty, "the button is free for another try")
    }

    /// The coach answered meanwhile: the refusal is reported, and the row shows what the backend now holds.
    @Test func aCancelRefusedByAStaleRowBringsTheRowUpToDate() async {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        repository.stored["request"] = request.declining(at: clock.now)
        repository.writeError = AppError.bookingNotActive

        viewModel.askToCancel(request)
        await viewModel.cancel(request)

        #expect(presentedError == .bookingNotActive && viewModel.agenda.waiting.isEmpty)
        #expect(viewModel.agenda.calledOff.first?.status == .declined)
    }

    /// Nothing that started, or is over, is offered its cancel: no question is raised for it. What becomes of a
    /// question that stood open past the start is `MySessionsCancelQuestionTests`'.
    @Test func onlyWhatIsStillAheadCanBeCancelled() async {
        let request = seed("request")
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        await viewModel.reload()
        #expect(viewModel.canCancel(request) && viewModel.canCancel(session))

        clock.advance(by: .day + 60)
        #expect(!viewModel.canCancel(request) && !viewModel.canCancel(session))
        viewModel.askToCancel(session)
        viewModel.askToCancel(request)
        #expect(repository.cancelledIDs.isEmpty && viewModel.confirmation == nil, "nothing is asked and nothing is sent")
    }

    /// A card opens the session's own page on the tab's path, handing over the booking for its first frame.
    @Test func aCardOpensTheSessionsPageOnTheTabsPath() {
        let session = seed("session", approved: true)

        makeViewModel().open(session)

        #expect(navigation.coachesPath == NavigationPath([SessionDestination(booking: session, role: .booker)]))
        #expect(navigation.homePath.isEmpty && navigation.chatPath.isEmpty)
    }

    /// Message opens the conversation with the session's coach as a page on the tab's path; a second tap while
    /// one is opening is dropped.
    @Test func messageOpensTheConversationWithTheCoachOnTheTabsPath() async throws {
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        #expect(viewModel.offersMessage(for: session))

        conversations.holdsRequests = true
        let first = Task { await viewModel.message(session) }
        await settle { conversations.isHolding }
        await viewModel.message(session)
        conversations.releaseRequests()
        await first.value

        let conversation = try #require(conversations.result)
        #expect(conversations.startedWith == [session.coachId])
        #expect(navigation.coachesPath == NavigationPath([ChatDestination(group: conversation)]))

        await viewModel.message(session)
        #expect(conversations.startedWith.count == 2 && navigation.coachesPath.count == 2, "free again once it opened")
    }

    /// A coach whose account is gone is offered no conversation and is not asked for; a start that failed was
    /// reported by the starter and opens nothing; a list that leads nowhere offers none.
    @Test func aDeletedCoachAFailedStartAndAListThatLeadsNowhereOpenNothing() async {
        let session = seed("session", approved: true)
        let gone = Booking.fixture(id: "gone", coach: .fixture(deleted: true), startsAt: Self.start)
        let viewModel = makeViewModel()

        #expect(!viewModel.offersMessage(for: gone))
        await viewModel.message(gone)
        #expect(conversations.startedWith.isEmpty, "nobody is asked for")

        conversations.result = nil
        await viewModel.message(session)
        #expect(conversations.startedWith == [session.coachId] && navigation.coachesPath.isEmpty)

        let bare = MySessionsViewModel(store: harness.myBookings,
                                       writer: harness.writer,
                                       words: harness.words,
                                       logger: harness.logger)
        #expect(!bare.offersMessage(for: session))
    }

    /// The conversation answers after the caller signed out: it is not theirs to open any more, and nothing is
    /// left on the stack for whoever signs in next.
    @Test func aConversationThatAnswersAfterTheCallerLeftOpensNothing() async {
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        conversations.holdsRequests = true
        let late = Task { await viewModel.message(session) }
        await settle { conversations.isHolding }

        harness.identity.currentUserID = nil
        conversations.releaseRequests()
        await late.value

        #expect(conversations.startedWith == [session.coachId] && navigation.coachesPath.isEmpty)
        #expect(harness.logger.count(in: .cache, at: .debug, mentioning: "previous caller dropped") == 1)

        harness.identity.currentUserID = "u-next"
        conversations.holdsRequests = true
        let stale = Task { await viewModel.message(session) }
        await settle { conversations.isHolding }
        harness.identity.currentUserID = TestFixtures.user.id
        conversations.releaseRequests()
        await stale.value
        #expect(navigation.coachesPath.isEmpty, "nor does one asked for by somebody else")
    }
}
