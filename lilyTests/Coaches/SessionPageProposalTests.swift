import Foundation
import Testing
@testable import lily

/// A new time on a session's page: the way to the page of free starts, the proposal that stands as each side
/// reads it, and its three answers through the page's one write path as they land. What a refusal, a lost
/// answer and a second tap do is in `SessionPageProposalOutcomeTests`. The fixture proposal would move the
/// session a day on.
@MainActor
struct SessionPageProposalTests {
    private typealias Copy = AppBranding.Coaches.NewTime

    private static let start = SessionPageHarness.start
    private static let newStart = start + .day

    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }
    private var logger: SpyLogger { harness.coaches.logger }

    /// "New time" hands the booking on screen on to the page of free starts, with the way back to this page,
    /// and writes nothing.
    @Test func newTimeLeadsOnToThePageOfFreeStarts() {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session)
        #expect(viewModel.actions.last == .newTime)

        viewModel.pickNewTime()

        #expect(harness.newTimes.values == [NewTimeDestination(booking: session, role: .booker)])
        #expect(harness.newTimes.values.first?.handOver != nil, "what that page leaves with comes back here")
        #expect(repository.sessionChanges.isEmpty)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "New time asked for booking session by the booker") == 1)
    }

    /// The person who booked moves no request, nobody proposes beside a proposal that stands, and nothing that
    /// has begun is moved: the action is not offered, and a tap asked of the model leads nowhere.
    @Test func aSideThatMayNotProposeIsLedNowhere() {
        let request = harness.makeViewModel(for: harness.seed("request"))
        let proposed = harness.makeViewModel(for: harness.seedProposed(by: .coach))
        request.pickNewTime()
        proposed.pickNewTime()
        #expect(!request.actions.contains(.newTime) && !proposed.actions.contains(.newTime))

        let begun = harness.makeViewModel(for: harness.seed("begun", approved: true))
        harness.clock.advance(by: .day)
        begun.pickNewTime()
        #expect(!begun.actions.contains(.newTime) && harness.newTimes.values.isEmpty)
    }

    /// The side that did not propose answers; the side that proposed reads whose answer it waits for, by the
    /// name a line calls them by, and may withdraw.
    @Test func theCardSaysWhoProposesAndWhatTheReaderDoesAboutIt() {
        let asked = harness.makeViewModel(for: harness.seedProposed(by: .coach))
        let card = asked.proposedTime
        #expect(card?.part == .answers && card?.title == Copy.proposes("Marta") && card?.waitingLine == nil)
        #expect(card?.proposal.startsAt == Self.newStart && card?.currentStart == Self.start)
        #expect(card?.currentEnd == Self.start + .hour && card?.proposal.endsAt == Self.newStart + .hour)
        #expect(asked.answersProposal && !asked.withdrawsProposal)
        #expect(asked.hasAnswerToGive(at: harness.clock.now), "Accept is the page's call to action")

        let own = harness.makeViewModel(for: harness.seedProposed(by: .coach, coached: true), role: .coach)
        let waiting = own.proposedTime
        #expect(waiting?.part == .waits && waiting?.title == Copy.youProposed)
        #expect(waiting?.waitingLine == Copy.waiting(for: "Piotr"))
        #expect(!own.answersProposal && own.withdrawsProposal && !own.hasAnswerToGive(at: harness.clock.now))
    }

    /// Both lines of the card name their day by its date, on the day before the session too: the time the
    /// session has stands inside "Instead of …", which takes a date in every language and never "Tomorrow", and
    /// the proposed time reads the same way beside it.
    @Test func theCardNamesBothDaysByTheirDate() throws {
        let session = harness.seed(approved: true).proposed(by: .coach, movingBy: .hour)
        let card = try #require(harness.makeViewModel(for: session).proposedTime)
        let format = SessionTimeFormat()
        let tomorrow = format.day(Self.start, relativeTo: harness.clock.now)
        #expect(tomorrow != format.day(Self.start), "the session and the proposed time are tomorrow by the page's clock")

        let replaced = card.replacedLine(format)
        #expect(replaced == Copy.instead(of: format.session(from: Self.start, to: Self.start + .hour)))
        #expect(replaced.contains(format.day(Self.start)) && !replaced.contains(tomorrow))
        let proposed = card.proposedLine(format)
        #expect(proposed == format.session(from: Self.start + .hour, to: Self.start + 2 * .hour))
        #expect(proposed.contains(format.day(Self.start)) && !proposed.contains(tomorrow))
    }

    /// Nothing stands without a proposal, nor once the session's own start or the proposed one has passed; a
    /// proposal by a side this build cannot name is told and nobody's to answer.
    @Test func theCardStandsOnlyWhileTheProposalDoes() {
        #expect(harness.makeViewModel(for: harness.seed("plain", approved: true)).proposedTime == nil)

        let later = harness.makeViewModel(for: harness.seedProposed(by: .coach))
        #expect(later.proposedTime(at: Self.start - 1) != nil && later.proposedTime(at: Self.start) == nil)

        let sooner = harness.seed("sooner", approved: true).proposed(by: .coach, movingBy: -2 * .hour)
        let earlier = harness.makeViewModel(for: sooner)
        let passes = Self.start - 2 * .hour
        #expect(earlier.proposedTime(at: passes - 1)?.part == .answers && earlier.proposedTime(at: passes) == nil)

        let unnamed = harness.seed("unnamed", approved: true).proposed(by: .unknown("operator"))
        let told = harness.makeViewModel(for: unnamed).proposedTime
        #expect(told?.part == .reads && told?.title == Copy.proposed && told?.waitingLine == nil)
    }

    /// An account that is gone keeps its whole placeholder where a name would be cut to its first word.
    @Test func aDeletedAccountIsNamedByItsPlaceholder() {
        let session = Booking.fixture(coach: .fixture(deleted: true), startsAt: Self.start).approving(at: Self.start - .day)
        let card = session.proposed(by: .coach).proposedTime(for: .booker, now: Self.start - .day)
        #expect(card?.part == .answers && card?.otherName == AppBranding.DeletedUser.name)
    }

    /// Accept asks nothing. The session moves, and what the page draws of it follows the booking the writer
    /// answered: the time, the calendar's event, the reminder. No second read follows.
    @Test func anAcceptedTimeMovesTheSessionOnItsPage() async {
        let viewModel = harness.makeViewModel(for: harness.seedProposed(by: .coach))
        await viewModel.loadIfStale()

        await viewModel.acceptProposal()

        #expect(viewModel.confirmation == nil && repository.sessionChanges == [.accepted(id: "session")])
        #expect(viewModel.booking?.startsAt == Self.newStart && viewModel.booking?.endsAt == Self.newStart + .hour)
        #expect(viewModel.booking?.status == .approved && viewModel.proposedTime == nil)
        #expect(viewModel.calendarDraft?.start == Self.newStart, "the calendar's event is the session as it now stands")
        let reminder = SessionStep(kind: .reminder, isDone: false, date: Self.newStart - AppConfig.Coaches.reminderLead)
        #expect(viewModel.steps.last == reminder, "the reminder follows the new start")
        #expect(viewModel.actions.last == .newTime && !viewModel.isWriting && harness.presentedError == nil)
        #expect(harness.coaches.myBookings.booking(id: "session")?.startsAt == Self.newStart, "My sessions follows")

        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs == ["session"], "the answer is the booking; no second read follows it")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking session moved to its proposed time") == 1)
    }

    /// The coach proposed another time for a request: the accept of the person who booked is its approval, and
    /// the page reads confirmed at the new time.
    @Test func acceptingATimeProposedForARequestConfirmsItOnThePage() async {
        let request = harness.seed().proposed(by: .coach)
        repository.stored[request.id] = request
        let viewModel = harness.makeViewModel(for: request)
        #expect(viewModel.steps.map(\.kind) == [.requested, .awaitingAnswer] && viewModel.proposedTime?.part == .answers)

        await viewModel.acceptProposal()

        #expect(viewModel.booking?.status == .approved && viewModel.booking?.startsAt == Self.newStart)
        #expect(viewModel.steps.map(\.kind) == [.requested, .confirmed, .reminder] && viewModel.cancel == .session)
    }

    /// A decline cannot be taken back, so it asks first; declined, the session keeps its time and another time
    /// can be asked for again.
    @Test func aDeclineAsksFirstAndTheSessionKeepsItsTime() async {
        let viewModel = harness.makeViewModel(for: harness.seedProposed(by: .coach))
        await viewModel.loadIfStale()

        viewModel.askToDeclineProposal()
        #expect(viewModel.confirmation == .declineProposal && repository.sessionChanges.isEmpty)
        #expect(viewModel.proposedTime != nil, "nothing is sent until the caller says so")

        await viewModel.confirm(.declineProposal)
        #expect(repository.sessionChanges == [.declined(id: "session")])
        #expect(viewModel.booking?.proposal == nil && viewModel.booking?.startsAt == Self.start)
        #expect(viewModel.proposedTime == nil && viewModel.actions.last == .newTime && harness.presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "the proposed one was turned down") == 1)
    }

    /// The side that proposed takes its proposal back after being asked; the lists behind the page are told.
    @Test func theProposerWithdrawsAfterBeingAsked() async {
        let viewModel = harness.makeViewModel(for: harness.seedProposed(by: .coach, coached: true), role: .coach)
        await viewModel.loadIfStale()

        viewModel.askToWithdrawProposal()
        #expect(viewModel.confirmation == .withdrawProposal && repository.sessionChanges.isEmpty)

        await viewModel.confirm(.withdrawProposal)
        #expect(repository.sessionChanges == [.withdrew(id: "request")])
        #expect(viewModel.booking?.proposal == nil && viewModel.booking?.startsAt == Self.start)
        #expect(viewModel.proposedTime == nil && harness.presentedError == nil)
        #expect(!viewModel.saysNewTimeWasTaken(at: harness.clock.now), "the session kept its time, as the question said")
        #expect(harness.coaches.changes.version == 1, "one change, the write's own")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "the proposed one was taken back") == 1)
    }

    /// The proposer accepts and declines nothing of their own, and the side that answers withdraws nothing.
    @Test func eachSideDoesOnlyItsPart() async {
        let own = harness.makeViewModel(for: harness.seedProposed(by: .coach, coached: true), role: .coach)
        await own.acceptProposal()
        own.askToDeclineProposal()
        await own.confirm(.declineProposal)
        #expect(own.confirmation == nil)

        let asked = harness.makeViewModel(for: harness.seedProposed(by: .coach))
        asked.askToWithdrawProposal()
        await asked.confirm(.withdrawProposal)
        #expect(asked.confirmation == nil && repository.sessionChanges.isEmpty)
    }

    /// A question left open past the session's start sends nothing, and neither does Accept.
    @Test func anAnswerGivenPastTheStartSendsNothing() async {
        let viewModel = harness.makeViewModel(for: harness.seedProposed(by: .coach))
        viewModel.askToDeclineProposal()
        #expect(viewModel.confirmation == .declineProposal)

        harness.clock.advance(by: .day)
        await viewModel.confirm(.declineProposal)
        await viewModel.acceptProposal()

        #expect(repository.sessionChanges.isEmpty && viewModel.proposedTime == nil)
    }
}
