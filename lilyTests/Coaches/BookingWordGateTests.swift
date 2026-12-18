import Foundation
import Testing
@testable import lily

/// The one rule for a write that is the caller's word on a booking, as the session's page, My sessions and the
/// Coaching pane all go by it. A copy from before the app was last in the background is read first; nothing is
/// written on one that could not be read, that the screen holds no more, or that stands otherwise than the
/// caller saw it. A cancel's question whose booking moved is put again only where its words change.
@MainActor
struct BookingWordGateTests {
    /// A screen's copy of one booking, which a read replaces with what the test says the backend holds.
    @MainActor
    final class Screen: BookingHolding {
        var held: BookingCopy?
        /// What a read answers, asked for in the stay it is sent in; `nil` for a read that fails.
        var backend: Booking?
        /// What happens while a read is out, before it answers.
        var whileReading: () -> Void = {}
        private(set) var reads = 0
        private let stays: AppStays

        init(holding booking: Booking?, stays: AppStays) {
            self.stays = stays
            held = booking.map { BookingCopy(booking: $0, stay: stays.current) }
            backend = booking
        }

        func copy(of bookingID: String) -> BookingCopy? {
            held?.booking.id == bookingID ? held : nil
        }

        func read(_ bookingID: String) async {
            reads += 1
            let asked = stays.current
            whileReading()
            guard let backend else { return }
            held = BookingCopy(booking: backend, stay: asked)
        }
    }

    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private let stays = AppStays()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let gate: BookingWordGate
    private let request = Booking.fixture(id: "b", startsAt: start)

    init() {
        errorCenter = ErrorCenter(logger: logger)
        gate = BookingWordGate(stays: stays, errorCenter: errorCenter, logger: logger)
    }

    private func warnings(_ fragment: String) -> Int {
        logger.count(in: .coaches, at: .warning, mentioning: "b", fragment)
    }

    @Test func aCopyOfThisStayIsJudgedAsItIsHeldAndNothingIsRead() async {
        let screen = Screen(holding: request, stays: stays)
        #expect(await gate.standing(of: request, about: .booking, in: screen) == .stands(request))

        let approved = request.approving(at: Self.start - .day)
        screen.held = BookingCopy(booking: approved, stay: stays.current)
        #expect(await gate.standing(of: request, about: .booking, in: screen) == .moved(approved))
        #expect(screen.reads == 0 && gate.stay == 0)
    }

    /// The scene going inactive counts no stay: only the background does, and the root view tells it.
    @Test func aCopyFromBeforeTheAppWasAwayIsReadOnceAndJudgedAsItThenStands() async {
        let screen = Screen(holding: request, stays: stays)
        stays.appWentToBackground()
        let approved = request.approving(at: Self.start - .day)
        screen.backend = approved

        #expect(await gate.standing(of: request, about: .booking, in: screen) == .moved(approved))
        #expect(screen.reads == 1 && gate.stay == 1)

        #expect(await gate.standing(of: approved, about: .booking, in: screen) == .stands(approved))
        #expect(screen.reads == 1, "a copy read in this stay is read no more")
    }

    @Test func aCopyThatCouldNotBeReadIsNotWrittenOn() async {
        let screen = Screen(holding: request, stays: stays)
        stays.appWentToBackground()
        screen.backend = nil

        #expect(await gate.standing(of: request, about: .booking, in: screen) == .unread)
        #expect(screen.reads == 1 && warnings("not read since the app's return") == 1)
    }

    /// The yes was given, the copy was old, and the scene reached the background before the read answered: the
    /// phone locked, the app swiped away. The read was made after the word, so the word is written on it; held
    /// against the stay the app is in by then, it would be dropped with nobody told.
    @Test func aCopyReadAfterTheWordIsNoOlderThanTheWordWhereverTheSceneWentMeanwhile() async {
        let screen = Screen(holding: request, stays: stays)
        stays.appWentToBackground()
        screen.whileReading = { [stays] in stays.appWentToBackground() }

        #expect(await gate.standing(of: request, about: .booking, in: screen) == .stands(request))
        #expect(screen.reads == 1 && stays.current == 2 && screen.held?.stay == 1)
        #expect(warnings("not read since the app's return") == 0 && errorCenter.current == nil)
    }

    /// A copy the screen was handed and has not read itself is of no stay the screen knows: it is read first,
    /// in whatever stay the word is given.
    @Test func aCopyTheScreenWasHandedIsReadBeforeAWordOnIt() async {
        let screen = Screen(holding: request, stays: stays)
        screen.held = BookingCopy(booking: request, stay: nil)
        let approved = request.approving(at: Self.start - .day)
        screen.backend = approved

        #expect(await gate.standing(of: request, about: .booking, in: screen) == .moved(approved))
        #expect(screen.reads == 1)

        screen.held = BookingCopy(booking: request, stay: nil)
        screen.backend = nil
        #expect(await gate.standing(of: request, about: .booking, in: screen) == .unread)
        #expect(screen.reads == 2 && warnings("not read since the app's return") == 1)
    }

    /// The question's own copy would pass on itself: with nothing held there is nothing to go by.
    @Test func aBookingTheScreenHoldsNoMoreIsNotWrittenOn() async {
        let screen = Screen(holding: nil, stays: stays)

        #expect(await gate.standing(of: request, about: .booking, in: screen) == .gone)
        #expect(screen.reads == 0 && warnings("held by its screen no more") == 1)
    }

    /// A word about the proposed time holds for that proposal alone.
    @Test func aWordAboutAProposalIsHeldAgainstTheProposal() async {
        let proposed = request.approving(at: Self.start - .day).proposed(by: .coach)
        let other = BookingProposal.fixture(id: "9e771e00-0000-4000-8000-000000000002",
                                            startsAt: proposed.startsAt + 2 * .day,
                                            for: proposed)
        let screen = Screen(holding: proposed.proposing(other), stays: stays)

        #expect(await gate.standing(of: proposed, about: .proposal, in: screen) == .moved(proposed.proposing(other)))
        #expect(await gate.standing(of: proposed, about: .booking, in: screen) == .stands(proposed.proposing(other)))
    }

    /// "Cancel this request?" for what is a session by now reads otherwise: asked again. "Cancel this
    /// session?" for a session that moved reads the same, word for word: the caller is told instead. With
    /// nothing left to cancel the screen already shows why.
    @Test func aCancelsQuestionIsPutAgainOnlyWhereItsWordsChange() {
        let moment = Self.start - .day
        let session = request.approving(at: Self.start - 2 * .day)
        let moved = session.proposed(by: .coach).acceptingProposal(at: moment)

        #expect(gate.asksAgain(toCancel: session, after: request, at: moment))
        #expect(errorCenter.current == nil && warnings("put again") == 1)

        #expect(!gate.asksAgain(toCancel: moved, after: session, at: moment))
        #expect(errorCenter.current?.error == .tryAgain && warnings("moved in time") == 1)

        errorCenter.dismiss()
        #expect(!gate.asksAgain(toCancel: session.cancelling(by: .coach), after: session, at: moment))
        #expect(!gate.asksAgain(toCancel: session, after: request, at: Self.start + .hour), "past the start")
        #expect(errorCenter.current == nil && warnings("nothing is left to cancel") == 2)
    }
}
