import Foundation
import Testing
@testable import lily

/// "Where it stands" on a session's page: the steps a booking has taken and the ones still to come, for every
/// way a booking can stand, judged at one moment, and the words each side reads them in.
@MainActor
struct SessionTimelineTests {
    /// The fixture session's start; it runs for an hour. It was asked for at `asked` and answered at `answered`.
    nonisolated private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private static let asked = Date(timeIntervalSince1970: 1_799_000_000)
    private static let answered = start - 2 * .day
    nonisolated private static let dayBefore = start - .day

    private let request = Booking.fixture(startsAt: start, createdAt: asked)
    private var session: Booking { request.approving(at: Self.answered) }

    private func steps(_ booking: Booking, as role: BookingRole = .booker, at now: Date = Self.dayBefore) -> [SessionStep] {
        SessionTimeline.steps(for: booking, role: role, now: now)
    }

    private func done(_ kind: SessionStep.Kind, at date: Date?) -> SessionStep {
        SessionStep(kind: kind, isDone: true, date: date)
    }

    private func ahead(_ kind: SessionStep.Kind, at date: Date? = nil) -> SessionStep {
        SessionStep(kind: kind, isDone: false, date: date)
    }

    @Test func aRequestWaitsForTheCoachsAnswer() {
        #expect(steps(request) == [done(.requested, at: Self.asked), ahead(.awaitingAnswer)])
        #expect(steps(request, as: .coach) == steps(request), "both sides read the same steps")
    }

    /// The reminder goes out an hour before the start and is listed only while it is still to come.
    @Test func aConfirmedSessionAheadShowsItsReminderWhileItIsStillToCome() {
        let reminder = Self.start - .hour
        #expect(steps(session) == [done(.requested, at: Self.asked),
                                   done(.confirmed, at: Self.answered),
                                   ahead(.reminder, at: reminder)])
        #expect(steps(session, at: reminder - 1).last == ahead(.reminder, at: reminder))
        #expect(steps(session, at: reminder).map(\.kind) == [.requested, .confirmed], "the reminder has gone out")
        #expect(steps(session, at: Self.start + 30 * .minute).map(\.kind) == [.requested, .confirmed],
                "a session under way has nothing ahead")
    }

    /// Once it has ended: that it took place, and for the person who booked, while the review is open, the way
    /// to rate it.
    @Test func aFinishedSessionEndsOnTheReviewWhileItIsOpen() {
        let later = Self.start + 2 * .hour
        let reviewable = session.read(by: .booker, now: later)
        let finished = done(.ended(.finished), at: Self.start + .hour)
        #expect(reviewable.canReview)
        #expect(steps(reviewable, at: later) == [done(.requested, at: Self.asked),
                                                 done(.confirmed, at: Self.answered),
                                                 finished,
                                                 ahead(.review)])
        #expect(steps(reviewable.markingReviewed(), at: later).last == finished, "a rated session offers no review")
        #expect(steps(session.read(by: .coach, now: later), as: .coach, at: later).last == finished)
        #expect(steps(reviewable, as: .coach, at: later).last == finished, "the coach is never asked to rate")
    }

    @Test func aDeclinedRequestEndsThere() {
        let declined = request.declining(at: Self.answered)
        #expect(steps(declined) == [done(.requested, at: Self.asked), done(.ended(.declined), at: Self.answered)])
    }

    /// A cancel is no answer: a withdrawn request was never confirmed, a cancelled session was. The booking keeps
    /// no time for the cancel.
    @Test func aCancelSaysWhoCalledItOffAndKeepsTheApprovalOfASession() {
        #expect(steps(request.cancelling(by: .booker)) == [done(.requested, at: Self.asked),
                                                           done(.ended(.cancelled(by: .booker)), at: nil)])
        #expect(steps(session.cancelling(by: .coach)) == [done(.requested, at: Self.asked),
                                                          done(.confirmed, at: Self.answered),
                                                          done(.ended(.cancelled(by: .coach)), at: nil)])
    }

    /// A request whose start passed unanswered is expired, whatever the booking loaded earlier still says.
    @Test func aRequestWhoseStartPassedIsExpiredAtItsStart() {
        #expect(steps(request, at: Self.start) == [done(.requested, at: Self.asked),
                                                   done(.ended(.expired), at: Self.start)])
    }

    /// A page stays open across the session's start and its end: the standing turns at the instant, not a
    /// second before.
    @Test func theStandingTurnsAtTheStartAndAtTheEndToTheSecond() {
        let end = Self.start + .hour
        #expect(steps(request, at: Self.start - 1).last == ahead(.awaitingAnswer))
        #expect(steps(request, at: Self.start).last == done(.ended(.expired), at: Self.start))
        #expect(steps(session, at: end - 1).last == done(.confirmed, at: Self.answered), "still under way")
        #expect(steps(session, at: end).last == done(.ended(.finished), at: end))
        #expect(steps(session, at: end).last?.title(for: session, role: .coach) == AppBranding.Coaches.Sessions.finished)
    }

    @Test func aStandingThisBuildCannotNameIsAnEndInItsOwnWord() throws {
        let json = ContractSamples.booking.replacingOccurrences(of: "\"pending\"", with: "\"rescheduled\"")
        let booking = try ContractSamples.decode(Booking.self, from: json)
        let timeline = steps(booking, at: booking.startsAt - .day)

        #expect(timeline.map(\.kind) == [.requested, .ended(.other("rescheduled"))])
        #expect(timeline.last?.title(for: booking, role: .booker) == "rescheduled")
    }

    /// The coach answered the request with another time: it is the person who booked who has yet to answer,
    /// and each side is told so, under the card that asks them or says who is waited for. A proposal whose
    /// time has passed asks nobody, and a confirmed session's proposal leaves its steps alone.
    @Test func aRequestWithATimeTheCoachProposedWaitsForThePersonWhoBooked() {
        typealias Copy = AppBranding.Coaches.SessionPage
        let proposed = request.proposed(by: .coach)
        let waiting = [done(.requested, at: Self.asked), ahead(.awaitingBooker)]

        #expect(steps(proposed) == waiting && steps(proposed, as: .coach) == waiting, "both sides read the same steps")
        #expect(steps(proposed).last?.title(for: proposed, role: .booker) == "Waiting for your answer")
        // The coach's line is a key of its own, which names the client in the languages that name a part.
        let coachs = steps(proposed).last?.title(for: proposed, role: .coach)
        #expect(coachs == Copy.awaitingClient(proposed.shownBookerName))
        #expect(coachs?.hasPrefix("Waiting for \(proposed.shownBookerName)'s answer") == true)
        #expect(proposed.proposedTime(for: .booker, now: Self.dayBefore)?.part == .answers, "as the card over them asks")

        let earlier = request.proposed(by: .coach, movingBy: -12 * .hour)
        #expect(steps(earlier).last == ahead(.awaitingBooker))
        #expect(steps(earlier, at: Self.start - 6 * .hour).last == ahead(.awaitingAnswer), "a time that passed asks nobody")
        #expect(steps(session.proposed(by: .coach)).map(\.kind) == [.requested, .confirmed, .reminder])
        #expect(steps(session.proposed(by: .booker)).map(\.kind) == [.requested, .confirmed, .reminder])
    }

    /// The accept of the person who booked confirms the request at the proposed time: the step names nobody,
    /// since the coach did not confirm it and the booking does not say who did.
    @Test func aSessionConfirmedByATakenTimeNamesNobody() {
        let taken = request.proposed(by: .coach).acceptingProposal(at: Self.answered)
        let confirmed = [taken, session].flatMap { booking in
            [BookingRole.booker, .coach].compactMap { role in
                steps(booking, as: role, at: Self.asked).first { $0.kind == .confirmed }?.title(for: booking, role: role)
            }
        }

        #expect(taken.status == .approved && steps(taken, at: Self.asked).map(\.kind).starts(with: [.requested, .confirmed]))
        #expect(confirmed == Array(repeating: AppBranding.Coaches.statusApproved, count: 4), "\(confirmed)")
    }

    /// The person who booked reads the coach's name where the coach is waited for; the coach reads "you".
    @Test func eachSideReadsTheStepsInItsOwnWords() {
        typealias Copy = AppBranding.Coaches.SessionPage
        let titles = { (booking: Booking, role: BookingRole) in
            steps(booking, as: role).map { $0.title(for: booking, role: role) }
        }

        #expect(titles(request, .booker) == [Copy.requested, "Waiting for Marta Kowalska's answer"])
        #expect(titles(request, .coach) == [Copy.requested, "Waiting for your answer"])
        #expect(titles(session, .booker) == [Copy.requested, "Confirmed", "Reminder an hour before"])
        #expect(titles(session, .coach) == titles(session, .booker), "a confirmed session reads alike on both sides")
        #expect(titles(request.declining(at: Self.answered), .booker).last == AppBranding.Coaches.statusDeclined)
        #expect(steps(request, at: Self.start).last?.title(for: request, role: .booker) == AppBranding.Coaches.statusExpired)

        let later = Self.start + 2 * .hour
        let reviewable = session.read(by: .booker, now: later)
        #expect(steps(reviewable, at: later).suffix(2).map { $0.title(for: reviewable, role: .booker) }
            == [AppBranding.Coaches.Sessions.finished, Copy.rate])
    }

    /// Who called a session off is named by their part, and "you" for the reader's own side.
    @Test func aCancelIsWordedForTheSideThatReadsIt() {
        typealias Copy = AppBranding.Coaches.SessionPage
        #expect(Copy.cancelled(by: .booker, for: .booker) == "Cancelled by you")
        #expect(Copy.cancelled(by: .coach, for: .booker) == "Cancelled by the coach")
        #expect(Copy.cancelled(by: .booker, for: .coach) == "Cancelled by the client")
        #expect(Copy.cancelled(by: .coach, for: .coach) == "Cancelled by you")
        #expect(Copy.cancelled(by: nil, for: .booker) == AppBranding.Coaches.statusCancelled)
        #expect(Copy.cancelled(by: .unknown("operator"), for: .coach) == AppBranding.Coaches.statusCancelled)
        #expect(SessionStep.Ending.cancelled(by: .coach).title(for: .booker) == "Cancelled by the coach")
    }

    /// A step's moment is the day as the agenda names it and the time, in the format's zone.
    @Test func aStepsMomentIsItsDayAndItsTime() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        let format = SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
        let asked = CoachTime.instant("2026-12-08", "18:02")

        #expect(format.moment(asked, relativeTo: CoachTime.instant("2026-12-08", "20:00")) == "Today, 18:02")
        #expect(format.moment(asked, relativeTo: CoachTime.instant("2026-12-12", "09:00")) == "Tue 8 Dec, 18:02")
    }
}
