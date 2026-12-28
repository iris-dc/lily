import Foundation
import Testing
@testable import lily

/// What a session's page asks before a write that cannot be taken back, in words, and what a card of My
/// sessions carries under its lines: both are decided here, where a test can ask them.
@MainActor
struct SessionQuestionTests {
    private typealias Dashboard = AppBranding.Coaches.Dashboard
    private typealias NewTime = AppBranding.Coaches.NewTime

    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// A cancel's question is the cards' own, for the side that asks.
    @Test(arguments: [BookingRole.booker, .coach])
    func aCancelIsAskedInTheCardsWords(role: BookingRole) {
        let session = ConfirmQuestion(SessionCancelQuestion(for: .session, as: role))
        let request = ConfirmQuestion(SessionCancelQuestion(for: .request, as: role))

        #expect(SessionConfirmation.cancelSession.question(as: role) == session)
        #expect(SessionConfirmation.cancelRequest.question(as: role) == request && request != session)
    }

    @Test func aDeclineOfARequestSaysThePersonIsTold() {
        let asked = SessionConfirmation.declineRequest.question(as: .coach)

        #expect(asked == ConfirmQuestion(title: Dashboard.declineTitle,
                                         message: Dashboard.answerMessage,
                                         confirmTitle: Dashboard.decline,
                                         keepTitle: Dashboard.keepRequest))
    }

    /// The decline of a proposed time tells the side that proposed it: the coach when the person who booked
    /// declines, that person when the coach does. A withdrawal says the session keeps its time, to either.
    @Test func aProposedTimesDeclineSaysWhoIsToldAndItsWithdrawalNot() {
        let byTheBooker = SessionConfirmation.declineProposal.question(as: .booker)
        let byTheCoach = SessionConfirmation.declineProposal.question(as: .coach)

        #expect(byTheBooker.message == NewTime.declineMessage(tellingTheCoach: true))
        #expect(byTheCoach.message == NewTime.declineMessage(tellingTheCoach: false) && byTheCoach.message != byTheBooker.message)
        #expect(byTheBooker.title == NewTime.declineTitle && byTheBooker.confirmTitle == NewTime.decline)
        #expect(byTheBooker.keepTitle == NewTime.notNow)

        let withdrawal = SessionConfirmation.withdrawProposal.question(as: .booker)
        #expect(withdrawal == SessionConfirmation.withdrawProposal.question(as: .coach))
        #expect(withdrawal == ConfirmQuestion(title: NewTime.withdrawTitle,
                                              message: NewTime.withdrawMessage,
                                              confirmTitle: NewTime.withdraw,
                                              keepTitle: NewTime.notNow))
    }

    /// A request offers its withdrawal; a confirmed session its cancel until it starts; one that is over the
    /// way to rate it while it may be reviewed. The clock is asked before the status: a request whose start
    /// passed in a list read a while ago is over, and offers no withdrawal.
    @Test func aCardsFootFollowsTheClockBeforeTheStatus() {
        let request = Booking.fixture(startsAt: Self.start)
        let session = request.approving(at: Self.start - .day)
        let before = Self.start - .hour

        #expect(request.cardFoot(now: before) == .request)
        #expect(request.cardFoot(now: Self.start) == .over(canRate: false), "expired by the clock, whatever the list says")
        #expect(session.cardFoot(now: before) == .confirmed(canCancel: true))
        #expect(session.cardFoot(now: Self.start) == .confirmed(canCancel: false), "begun: nothing to call off")
        #expect(session.cardFoot(now: session.endsAt) == .over(canRate: false))

        let finished = Booking.reviewable()
        #expect(finished.cardFoot(now: finished.endsAt + .hour) == .over(canRate: true))
        #expect(request.declining(at: before).cardFoot(now: before) == .over(canRate: false))
    }
}
