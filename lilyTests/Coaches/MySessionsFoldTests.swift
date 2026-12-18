import Foundation
import Testing
@testable import lily

/// My sessions' two folding sections, "Called off" and "Past": folded to their headings at first, opened one by
/// one, shown a batch of their sessions at a time, and still counting what joins them while they are folded.
@MainActor
struct MySessionsFoldTests {
    /// The fixture session's start, an hour long; the clock stands a day before it.
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private let harness = CoachHarness()
    private let clock = DateClock(start - .day)
    private var repository: FakeBookingRepository { harness.bookings }

    private func makeViewModel() -> MySessionsViewModel {
        MySessionsViewModel(store: harness.myBookings,
                            writer: harness.writer,
                            words: harness.words,
                            logger: harness.logger,
                            now: { [clock] in clock.now })
    }

    @discardableResult
    private func seed(_ id: String, approved: Bool = false, startsIn offset: TimeInterval = 0) -> Booking {
        let request = Booking.fixture(id: id, startsAt: Self.start + offset)
        let booking = approved ? request.approving(at: Self.start - 2 * .day) : request
        repository.stored[id] = booking
        return booking
    }

    /// What was called off and what is over stand folded to their headings: no card of theirs is drawn until
    /// the caller opens one, each by itself, and a tap on an open heading folds it again.
    @Test func whatWasCalledOffAndWhatIsOverStartFolded() async {
        let cancelled = seed("cancelled", approved: true, startsIn: .hour).cancelling(by: .booker)
        repository.stored["cancelled"] = cancelled
        let finished = seed("finished", approved: true, startsIn: -3 * .day)
        let viewModel = makeViewModel()
        await viewModel.reload()

        #expect(viewModel.agenda.calledOff == [cancelled] && viewModel.agenda.past == [finished])
        for section in FoldedSessions.allCases {
            #expect(!viewModel.fold(of: section).isOpen && viewModel.shown(section).isEmpty)
        }

        viewModel.toggle(.past)
        #expect(viewModel.fold(of: .past).isOpen && viewModel.shown(.past) == [finished])
        #expect(!viewModel.fold(of: .calledOff).isOpen && viewModel.shown(.calledOff).isEmpty, "each opens by itself")

        viewModel.toggle(.past)
        #expect(!viewModel.fold(of: .past).isOpen && viewModel.shown(.past).isEmpty, "folded again")
        #expect(!makeViewModel().fold(of: .past).isOpen, "and a pane made anew starts folded")
    }

    /// An open section shows a batch of its sessions, the latest first, a batch more for every "Show more" and
    /// the first batch again on "Show less".
    @Test func anOpenSectionShowsItsSessionsABatchAtATime() async {
        let batch = AppConfig.Coaches.foldedSessionsBatch
        let ids = (1...(batch + 2)).map { "over-\($0)" }
        for (index, id) in ids.enumerated() {
            seed(id, approved: true, startsIn: -TimeInterval(index + 2) * .day)
        }
        let viewModel = makeViewModel()
        await viewModel.reload()

        viewModel.toggle(.past)
        #expect(viewModel.shown(.past).map(\.id) == Array(ids.prefix(batch)))
        #expect(viewModel.fold(of: .past).hasMore(of: ids.count) && !viewModel.fold(of: .past).canShowLess)

        viewModel.showMore(of: .past)
        #expect(viewModel.shown(.past).map(\.id) == ids && viewModel.fold(of: .past).canShowLess)
        #expect(!viewModel.fold(of: .past).hasMore(of: ids.count))

        viewModel.showLess(of: .past)
        #expect(viewModel.shown(.past).map(\.id) == Array(ids.prefix(batch)))
    }

    /// What the pane's column settles on names the folded cards that are drawn, section by section: none while
    /// a section is folded, so every way a section shows more or fewer cards is a change the column moves, and
    /// nothing else of the fold is.
    @Test func theColumnIsToldWhichFoldedCardsAreDrawn() async {
        let batch = AppConfig.Coaches.foldedSessionsBatch
        let ids = (1...(batch + 1)).map { "over-\($0)" }
        for (index, id) in ids.enumerated() {
            seed(id, approved: true, startsIn: -TimeInterval(index + 2) * .day)
        }
        repository.stored["cancelled"] = seed("cancelled", approved: true, startsIn: .hour).cancelling(by: .booker)
        let viewModel = makeViewModel()
        await viewModel.reload()
        let agenda = viewModel.agenda
        #expect(viewModel.foldedCards(in: agenda) == [[], []], "folded: no card of theirs stands in the column")

        viewModel.toggle(.past)
        #expect(viewModel.foldedCards(in: agenda) == [[], Array(ids.prefix(batch))], "opened: its first batch")
        viewModel.showMore(of: .past)
        #expect(viewModel.foldedCards(in: agenda) == [[], ids])
        viewModel.showLess(of: .past)
        #expect(viewModel.foldedCards(in: agenda) == [[], Array(ids.prefix(batch))])
        viewModel.toggle(.calledOff)
        #expect(viewModel.foldedCards(in: agenda) == [["cancelled"], Array(ids.prefix(batch))], "in the sections' order")
        viewModel.toggle(.past)
        #expect(viewModel.foldedCards(in: agenda) == [["cancelled"], []])
    }

    /// A session cancelled while its section is folded joins the ones called off behind the heading: the
    /// heading counts it and no card is drawn for it.
    @Test func aSessionCancelledJoinsTheFoldedSectionBehindItsHeading() async {
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        await viewModel.reload()
        let before = viewModel.agenda.cards

        await viewModel.cancel(session)

        #expect(viewModel.agenda.calledOff.map(\.id) == ["session"] && viewModel.shown(.calledOff).isEmpty)
        #expect(viewModel.agenda.cards != before, "the cards are told that one left its section")
    }
}
