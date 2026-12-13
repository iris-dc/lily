import Foundation
import Testing
@testable import lily

/// Who may do what about a new time and the notes, for each way a booking stands, each side and each side of the
/// clock; and the copies a booking takes when a proposal is made, answered or overtaken.
struct BookingProposalRulesTests {
    /// The fixture session's start, an hour long.
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private static let before = start - .day
    private static let sides: [BookingRole] = [.booker, .coach]

    private let request = Booking.fixture(startsAt: start)
    private var session: Booking { request.approving(at: Self.start - 2 * .day) }

    /// Every way a booking stands that the backend names, as the fixture reaches it.
    private var standings: [(name: String, booking: Booking)] {
        [("pending", request), ("approved", session), ("declined", request.declining(at: Self.before)),
         ("cancelled", session.cancelling(by: .booker))]
    }

    @Test func eitherSideOfAConfirmedSessionAndTheCoachOfARequestMayPropose() {
        #expect(session.canPropose(as: .booker, now: Self.before) && session.canPropose(as: .coach, now: Self.before))
        #expect(request.canPropose(as: .coach, now: Self.before))
        #expect(!request.canPropose(as: .booker, now: Self.before), "a request is the coach's to move")
        #expect(!session.canPropose(as: .unknown("operator"), now: Self.before))
        for (name, booking) in standings.suffix(2) {
            for side in Self.sides {
                #expect(!booking.canPropose(as: side, now: Self.before), "\(name), \(side.wireName)")
            }
        }
    }

    /// The start is the last moment: to the second, for a session and for a request, which is expired by then.
    @Test func nothingIsProposedOnceTheBookingStarted() {
        let lastMoment = Self.start - 1
        #expect(session.canPropose(as: .booker, now: lastMoment) && request.canPropose(as: .coach, now: lastMoment))
        for booking in [session, request] {
            for side in Self.sides {
                #expect(!booking.canPropose(as: side, now: Self.start))
                #expect(!booking.canPropose(as: side, now: Self.start + 2 * .hour))
            }
        }
    }

    @Test func aProposalIsAnsweredByTheOtherSideAndWithdrawnByItsOwn() {
        let now = Self.before
        let byCoach = session.proposed(by: .coach)
        let byBooker = session.proposed(by: .booker)

        #expect(byCoach.mustAnswerProposal(as: .booker, now: now) && !byCoach.mustAnswerProposal(as: .coach, now: now))
        #expect(byCoach.canWithdrawProposal(as: .coach, now: now) && !byCoach.canWithdrawProposal(as: .booker, now: now))
        #expect(byBooker.mustAnswerProposal(as: .coach, now: now) && !byBooker.mustAnswerProposal(as: .booker, now: now))
        #expect(byBooker.canWithdrawProposal(as: .booker, now: now) && !byBooker.canWithdrawProposal(as: .coach, now: now))
        for side in Self.sides {
            #expect(!byCoach.canPropose(as: side, now: now), "one proposal at a time")
            #expect(!session.mustAnswerProposal(as: side, now: now) && !session.canWithdrawProposal(as: side, now: now))
        }
        let stranger = BookingRole.unknown("operator")
        #expect(!byCoach.mustAnswerProposal(as: stranger, now: now) && !byCoach.canWithdrawProposal(as: stranger, now: now))

        let pending = request.proposed(by: .coach)
        #expect(pending.mustAnswerProposal(as: .booker, now: now) && pending.canWithdrawProposal(as: .coach, now: now))
    }

    /// A proposal stands until its own start or the booking's passes, whichever comes first, and no longer than
    /// the booking is a request or a confirmed session.
    @Test func aProposalStandsOnlyWhileItCanStillBeAnswered() {
        let later = session.proposed(by: .coach, movingBy: .day)
        #expect(later.standingProposal(now: Self.start - 1) != nil)
        #expect(later.standingProposal(now: Self.start) == nil, "the session itself has started")
        #expect(later.proposal != nil, "what the backend sent is kept as it came")

        let earlier = session.proposed(by: .booker, movingBy: -6 * .hour)
        #expect(earlier.standingProposal(now: Self.start - 6 * .hour - 1) != nil)
        #expect(earlier.standingProposal(now: Self.start - 6 * .hour) == nil, "the proposed start has passed")
        #expect(!earlier.mustAnswerProposal(as: .coach, now: Self.start - .hour))
        #expect(!earlier.canWithdrawProposal(as: .booker, now: Self.start - .hour))
        #expect(earlier.canPropose(as: .booker, now: Self.start - .hour), "a proposal that lapsed leaves room for another")

        let expired = request.proposed(by: .coach, movingBy: .day)
        #expect(expired.standingProposal(now: Self.start) == nil && expired.status(now: Self.start) == .expired)
    }

    @Test func onlyTheCoachOfAConfirmedSessionThatEndedWritesNotes() {
        let end = session.endsAt
        #expect(session.canWriteNotes(as: .coach, now: end) && session.canWriteNotes(as: .coach, now: end + 30 * .day))
        #expect(!session.canWriteNotes(as: .coach, now: end - 1), "not while it is under way")
        #expect(!session.canWriteNotes(as: .booker, now: end) && !session.canWriteNotes(as: .unknown("operator"), now: end))
        for (name, booking) in standings where name != "approved" {
            #expect(!booking.canWriteNotes(as: .coach, now: end), "\(name)")
        }
        let noted = session.writingNotes(SessionNotesDraft(summary: "Serve"), at: end)
        #expect(noted.canWriteNotes(as: .coach, now: end + .hour), "notes that stand can be edited")
    }

    /// The backend takes no notes about someone whose account is gone, so the coach is offered none to write:
    /// not the first ones, and no edit of the ones that stand.
    @Test func noNotesAreWrittenForSomeoneWhoseAccountIsGone() throws {
        let end = session.endsAt
        let gone = try session.withBookerGone()
        #expect(gone.isBookerDeleted && gone.status == .approved && gone.hasEnded(now: end))
        #expect(!gone.canWriteNotes(as: .coach, now: end) && !gone.canWriteNotes(as: .coach, now: end + 30 * .day))

        let noted = try session.writingNotes(SessionNotesDraft(summary: "Serve"), at: end).withBookerGone()
        #expect(noted.notes?.summary == "Serve" && !noted.canWriteNotes(as: .coach, now: end + .hour), "read, not edited")
        #expect(session.canWriteNotes(as: .coach, now: end), "the same session while its booker is still there")
    }

    /// A status the backend wrote itself and the booking carries as it came: a request that expired, and one
    /// this build cannot name. Nothing is offered for either, to either side, whatever the device's clock says.
    @Test func nothingIsOfferedForAnExpiredOrAnUnnamedStatus() throws {
        let expired = request.read(by: .booker, now: Self.start)
        let json = ContractSamples.booking.replacingOccurrences(of: #""status":"pending""#, with: #""status":"on_hold""#)
        let unnamed = try ContractSamples.decode(Booking.self, from: json)
        #expect(expired.status == .expired && unnamed.status == .unknown("on_hold"))

        for booking in [expired, unnamed] {
            let proposed = booking.proposed(by: .coach)
            let moments = [booking.startsAt - .day, booking.endsAt + .day]
            for side in Self.sides {
                for now in moments {
                    #expect(!booking.canPropose(as: side, now: now) && !proposed.canPropose(as: side, now: now))
                    #expect(!proposed.mustAnswerProposal(as: side, now: now) && !proposed.canWithdrawProposal(as: side, now: now))
                    #expect(!booking.canWriteNotes(as: side, now: now), "\(booking.status.wireName), \(side.wireName)")
                }
            }
            #expect(proposed.standingProposal(now: moments[0]) == nil && proposed.heldHalfHours(now: moments[0]).isEmpty)
            #expect(!booking.canCancel(now: moments[0]) && !booking.canAnswer(now: moments[0]))
        }
    }

    /// An accepted time moves the session and leaves nothing to answer; a request is approved by it, a confirmed
    /// session keeps the approval it had.
    @Test func anAcceptedProposalMovesTheSessionAndApprovesARequest() {
        let answered = Self.before
        let proposal = BookingProposal.fixture(startsAt: Self.start + .day, for: request)

        let moved = session.proposing(proposal).acceptingProposal(at: answered)
        #expect(moved.startsAt == proposal.startsAt && moved.endsAt == proposal.endsAt && moved.proposal == nil)
        #expect(moved.status == .approved && moved.answeredAt == session.answeredAt, "its approval stays")
        #expect(moved.endsAt.timeIntervalSince(moved.startsAt) == .hour, "the session keeps its length")

        let approved = request.proposing(proposal).acceptingProposal(at: answered)
        #expect(approved.status == .approved && approved.answeredAt == answered && approved.startsAt == proposal.startsAt)
        #expect(session.acceptingProposal(at: answered) == session, "nothing to accept changes nothing")
    }

    /// A declined or withdrawn proposal leaves the booking as it was; the coach's answer and a cancel take a
    /// standing proposal with them.
    @Test func aProposalGoesWhenItIsDroppedOrTheBookingIsSettledOtherwise() {
        #expect(session.proposed().droppingProposal() == session)
        let pending = request.proposed(by: .coach)

        let approved = pending.approving(at: Self.before)
        #expect(approved.proposal == nil && approved.startsAt == request.startsAt && approved.status == .approved)
        #expect(pending.declining(at: Self.before).proposal == nil)
        #expect(pending.cancelling(by: .booker).proposal == nil && session.proposed().cancelling(by: .coach).proposal == nil)
    }

    /// A read leaves out a proposal once its start has passed, or the booking's own when that comes first, as
    /// the backend's read does, and nothing else of the booking.
    @Test func aReadLeavesOutAProposalWhoseStartPassed() {
        let proposed = session.proposed(by: .coach, movingBy: -6 * .hour)
        let lapse = Self.start - 6 * .hour

        #expect(proposed.read(by: .booker, now: lapse - 1).proposal == proposed.proposal)
        #expect(proposed.read(by: .booker, now: lapse).proposal == nil)
        #expect(proposed.read(by: .coach, now: lapse).startsAt == session.startsAt)
        let later = session.proposed(by: .coach, movingBy: .day)
        #expect(later.read(by: .booker, now: Self.start - 1).proposal == later.proposal)
        #expect(later.read(by: .booker, now: Self.start).proposal == nil, "the session began: nothing is left to answer")
        #expect(later.read(by: .coach, now: Self.start).status == .approved)
        let noted = session.writingNotes(SessionNotesDraft(summary: "Serve"), at: session.endsAt)
        #expect(noted.read(by: .booker, now: session.endsAt + .day).notes == noted.notes, "both sides read the notes")
        #expect(noted.read(by: .coach, now: session.endsAt + .day).notes == noted.notes)
    }

    /// The first save stamps when the notes were written; an edit keeps that and says when it was made.
    @Test func notesAreWrittenOnceAndEditedAfter() {
        let end = session.endsAt
        let first = session.writingNotes(SessionNotesDraft(summary: "  Serve toss \n", homework: "  "), at: end + .hour)
        #expect(first.notes == BookingNotes(summary: "Serve toss", writtenAt: end + .hour))

        let edited = first.writingNotes(SessionNotesDraft(summary: "Serve toss, higher", homework: " Fifty tosses a day "),
                                        at: end + .day)
        #expect(edited.notes == BookingNotes(summary: "Serve toss, higher",
                                             homework: "Fifty tosses a day",
                                             writtenAt: end + .hour,
                                             updatedAt: end + .day))
        #expect(edited.startsAt == session.startsAt && edited.status == .approved, "nothing else moves")
    }

    /// What a booking keeps from other people: its own half hours while it holds its time, and the proposed ones
    /// while the proposal stands.
    @Test func aStandingProposalHoldsItsHalfHoursBesideTheBookingsOwn() {
        let proposed = session.proposed(by: .coach, movingBy: .day)
        let own = [Self.start, Self.start + 30 * .minute]
        let asked = own.map { $0 + .day }

        #expect(session.heldHalfHours(now: Self.before) == own)
        #expect(proposed.heldHalfHours(now: Self.before) == own + asked)
        #expect(proposed.heldHalfHours(now: Self.start) == own, "the proposal lapsed with the session's start")
        #expect(proposed.droppingProposal().heldHalfHours(now: Self.before) == own)
        #expect(request.proposed(by: .coach).heldHalfHours(now: Self.start).isEmpty, "an expired request holds nothing")
        #expect(session.cancelling(by: .coach).heldHalfHours(now: Self.before).isEmpty)

        let dayAfter = (Self.start + .day - .hour)..<(Self.start + .day + .hour)
        #expect(proposed.holdsTime(in: dayAfter, now: Self.before), "a schedule of the proposed date lists the booking")
        #expect(!session.holdsTime(in: dayAfter, now: Self.before))
        #expect(session.holdsTime(in: Self.before..<(Self.start + .hour), now: Self.before))
        #expect(!proposed.cancelling(by: .coach).holdsTime(in: dayAfter, now: Self.before))
    }
}
