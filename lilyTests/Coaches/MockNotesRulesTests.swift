import Foundation
import Testing
@testable import lily

/// The mock's rules for a session's notes are the contact plan's 3.2: written by the coach of a confirmed session
/// that ended, replaced by a later save that keeps when they were first written, read by both sides, and refused
/// in the backend's order.
@MainActor
struct MockNotesRulesTests {
    private static let draft = SessionNotesDraft(summary: "  We worked on the serve toss. ", homework: " Fifty tosses a day.\n")

    private let world = MockCoachWorld()
    private let coaching = MockCoachWorld(callerIsCoach: true)
    private var mock: MockCoachRepository { coaching.mock }
    private let finished = MockCoachFixtures.piotrFinishedSessionID
    private let mia = MockCoachFixtures.miaSessionID
    /// A session of Felix with Marta: nothing of the caller's.
    private let strangersID = "b00c1e00-0000-4000-8000-000000000011"

    @Test func theCoachWritesTheNotesOfAFinishedSession() async throws {
        let noted = try await mock.saveNotes(id: finished, Self.draft)
        let notes = try #require(noted.notes)

        #expect(notes.summary == "We worked on the serve toss." && notes.homework == "Fifty tosses a day.")
        #expect(notes.writtenAt == MockCoachWorld.start && notes.updatedAt == nil)
        #expect(noted.status == .approved && noted.bookerName == "Piotr" && noted.coachId == TestFixtures.user.id)
        #expect(try await mock.booking(id: finished) == noted)
        #expect(try await mock.bookings(as: .coach).first { $0.id == finished }?.notes == notes, "the list carries them too")
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "notes of booking", finished, "written") == 1)
        #expect(!coaching.logger.entries.contains { $0.message.contains("toss") }, "ids only: the notes are not for the log")
    }

    /// A later save replaces both parts and says when; when the notes were first written stays.
    @Test func anEditReplacesBothPartsAndKeepsWhenTheyWereWritten() async throws {
        _ = try await mock.saveNotes(id: finished, Self.draft)
        coaching.clock.advance(by: .day)

        let edited = try await mock.saveNotes(id: finished, SessionNotesDraft(summary: "Serve toss, higher"))
        let notes = try #require(edited.notes)

        #expect(notes.summary == "Serve toss, higher" && notes.homework == nil, "a blank homework is none")
        #expect(notes.writtenAt == MockCoachWorld.start && notes.updatedAt == MockCoachWorld.start + .day)
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "notes of booking", "edited") == 1)
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "notes of booking", "written") == 1)
    }

    /// The seeded notes of the caller's session with Marta, as the person who booked reads them.
    @Test func thePersonWhoBookedReadsTheNotes() async throws {
        let session = try await world.mock.booking(id: MockCoachFixtures.callerNotedBookingID)
        let notes = try #require(session.notes)

        #expect(notes.summary == MockCoachFixtures.notesSummary && notes.homework == MockCoachFixtures.notesHomework)
        #expect(notes.writtenAt == session.endsAt + 2 * .hour && notes.updatedAt == nil)
        #expect(session.role(of: TestFixtures.user.id) == .booker)
        #expect(!session.canWriteNotes(as: .booker, now: MockCoachWorld.start), "reading is all the booker does")
    }

    /// The session is over at its end, to the second, and not before.
    @Test func notesWaitForTheSessionsEnd() async throws {
        coaching.clock.now = CoachTime.instant("2026-12-12", "10:59")
        await #expect(throws: AppError.bookingNotEnded, "still under way") { try await mock.saveNotes(id: mia, Self.draft) }
        #expect(try await mock.booking(id: mia).notes == nil)

        coaching.clock.now = CoachTime.instant("2026-12-12", "11:00")
        let noted = try await mock.saveNotes(id: mia, Self.draft)
        #expect(noted.notes?.writtenAt == CoachTime.instant("2026-12-12", "11:00"))
    }

    /// Laurel's order: the body is judged before the handler runs (`@Valid` on the controller), so a summary
    /// with nothing in it is a bare `400` whoever sends it, a guest aside; then who the caller is to the
    /// booking; then how the booking stands (`BookingNotes.requireOver`), no confirmed session before one that
    /// has not ended.
    @Test func theRefusalsComeInTheBackendsOrder() async throws {
        let empty = SessionNotesDraft(summary: "  ")
        let noted = MockCoachFixtures.callerNotedBookingID

        for id in [strangersID, noted, mia, finished, MockCoachFixtures.piotrRequestID] {
            await #expect(throws: AppError.bookingActionFailed, "a body the validation refuses, whoever sends it: \(id)") {
                try await mock.saveNotes(id: id, empty)
            }
        }
        await #expect(throws: AppError.bookingActionFailed) { try await world.mock.saveNotes(id: noted, empty) }

        await #expect(throws: AppError.bookingNotFound) { try await mock.saveNotes(id: strangersID, Self.draft) }
        await #expect(throws: AppError.notYourBooking, "the notes are the coach's to write") {
            try await mock.saveNotes(id: noted, Self.draft)
        }
        await #expect(throws: AppError.notYourBooking) { try await world.mock.saveNotes(id: noted, Self.draft) }
        await #expect(throws: AppError.bookingNotEnded) { try await mock.saveNotes(id: mia, Self.draft) }
        await #expect(throws: AppError.bookingNotActive, "a request is no session yet") {
            try await mock.saveNotes(id: MockCoachFixtures.piotrRequestID, Self.draft)
        }
        _ = try await mock.cancel(id: mia)
        await #expect(throws: AppError.bookingNotActive) { try await mock.saveNotes(id: mia, Self.draft) }

        coaching.identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await mock.saveNotes(id: finished, empty) }
    }

    /// Nothing more is written about someone whose account is gone (`BOOKING_NOT_ACTIVE`): said after "no
    /// confirmed session" and before "not over yet", and the booking's own rule offers no sheet for it.
    @Test func notesForSomeoneWhoseAccountIsGoneAreRefused() async throws {
        for id in [finished, mia] {
            let stored = try #require(mock.storedBookings[id])
            mock.storedBookings[id] = try stored.withBookerGone()
        }

        await #expect(throws: AppError.bookingNotActive) { try await mock.saveNotes(id: finished, Self.draft) }
        await #expect(throws: AppError.bookingNotActive, "said before the session's end is asked") {
            try await mock.saveNotes(id: mia, Self.draft)
        }
        let session = try await mock.booking(id: finished)
        #expect(session.isBookerDeleted && session.notes == nil && session.hasEnded(now: MockCoachWorld.start))
        #expect(!session.canWriteNotes(as: .coach, now: MockCoachWorld.start), "the rule agrees: no sheet is offered")
    }

    /// A save of the two texts the booking carries already changes nothing, as the backend answers a repeat:
    /// no edit is stamped and none is logged.
    @Test func aSaveOfTheSameTwoTextsIsNoEdit() async throws {
        let noted = try await mock.saveNotes(id: finished, Self.draft)
        coaching.clock.advance(by: .day)

        let sameTexts = SessionNotesDraft(summary: "We worked on the serve toss.", homework: "Fifty tosses a day.")
        let again = try await mock.saveNotes(id: finished, sameTexts)

        #expect(again.notes == noted.notes && again.notes?.updatedAt == nil)
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "notes of booking", "edited") == 0)
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "notes of booking", "written") == 1)
    }

    /// The coach takes the notes down: the booking answers without them, a repeat with none answers it again,
    /// and notes written afterwards are first notes once more.
    @Test func theCoachRemovesTheNotes() async throws {
        let noted = try await mock.saveNotes(id: finished, Self.draft)

        let bare = try await mock.removeNotes(id: finished)

        #expect(noted.notes != nil && bare.notes == nil && bare.status == .approved && bare.id == finished)
        #expect(try await mock.booking(id: finished) == bare)
        #expect(try await mock.removeNotes(id: finished) == bare, "a repeat with none answers the booking")
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "notes of booking", finished, "removed") == 1)

        coaching.clock.advance(by: .day)
        let rewritten = try await mock.saveNotes(id: finished, Self.draft)
        #expect(rewritten.notes?.writtenAt == MockCoachWorld.start + .day && rewritten.notes?.updatedAt == nil)
    }

    /// Like the backend's `remove`: the coach alone, and nothing is asked of how the booking stands, so a
    /// session that carries no notes is answered as it is, under way or not.
    @Test func onlyTheCoachRemovesTheNotes() async throws {
        let noted = MockCoachFixtures.callerNotedBookingID

        await #expect(throws: AppError.notYourBooking) { try await world.mock.removeNotes(id: noted) }
        #expect(try await world.mock.booking(id: noted).notes != nil, "a refusal removes nothing")
        await #expect(throws: AppError.notYourBooking) { try await mock.removeNotes(id: noted) }
        await #expect(throws: AppError.bookingNotFound) { try await mock.removeNotes(id: strangersID) }
        let upcoming = try await mock.removeNotes(id: mia)
        #expect(upcoming.id == mia && upcoming.notes == nil && upcoming.status == .approved)

        world.identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await world.mock.removeNotes(id: noted) }
    }

    /// The lengths are the backend's, in code points; what is over them is a bare `400` and nothing is written.
    @Test func notesOverTheirLengthAreTheRoutesFallback() async throws {
        let summaryLimit = AppConfig.Coaches.notesSummaryLimit
        let homeworkLimit = AppConfig.Coaches.notesHomeworkLimit
        let tooLong = SessionNotesDraft(summary: String(repeating: "s", count: summaryLimit + 1))
        let tooMuch = SessionNotesDraft(summary: "Serve", homework: String(repeating: "h", count: homeworkLimit + 1))

        for draft in [tooLong, tooMuch] {
            await #expect(throws: AppError.bookingActionFailed) { try await mock.saveNotes(id: finished, draft) }
        }
        #expect(try await mock.booking(id: finished).notes == nil)

        let atTheLimits = SessionNotesDraft(summary: String(repeating: "🎾", count: summaryLimit),
                                            homework: String(repeating: "🎾", count: homeworkLimit))
        let noted = try await mock.saveNotes(id: finished, atTheLimits)
        #expect(noted.notes?.summary.codePointCount == summaryLimit && noted.notes?.homework?.codePointCount == homeworkLimit)
    }
}
