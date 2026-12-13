import Foundation
import Testing
@testable import lily

/// What a session's page shows of the coach's notes: to each side, for each standing of the booking, on either
/// side of the session's end; and which copy of the booking it draws after a save or a removal.
@MainActor
struct SessionNotesContentTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// The fixture offer is an hour long.
    private static let end = start + .hour
    private static let draft = SessionNotesDraft(summary: "Serve toss", homework: "Fifty tosses a day")

    private let request = Booking.fixture(startsAt: start)
    private var session: Booking { request.approving(at: Self.start - .day) }
    private var noted: Booking { session.writingNotes(Self.draft, at: Self.end + .hour) }

    /// What the section draws for `role`, at the session's end unless a test says when.
    private func content(_ booking: Booking, _ role: BookingRole, at moment: Date? = nil) -> SessionNotesContent {
        SessionNotesContent(booking: booking, role: role, now: moment ?? Self.end)
    }

    @Test func theCoachOfAFinishedSessionIsInvitedToWriteAndThePersonWhoBookedSeesNothing() {
        #expect(content(session, .coach) == .invitation)
        #expect(content(session, .booker) == .nothing)
        #expect(content(session, .unknown("operator")) == .nothing, "a side this build cannot name writes nothing")
        #expect(content(session, .coach, at: Self.end + 30 * .day) == .invitation, "however long ago it was")
    }

    /// The session is over at its end, to the second, and not before.
    @Test func nothingIsOfferedBeforeTheSessionEnded() {
        let before: [Date] = [Self.start - .day, Self.start, Self.end - 1]
        for moment in before {
            #expect(content(session, .coach, at: moment) == .nothing, "\(moment)")
            #expect(content(session, .booker, at: moment) == .nothing, "\(moment)")
        }
        #expect(content(session, .coach, at: Self.end) == .invitation)
    }

    /// A request nobody answered, one that was declined and a session that was called off take no notes.
    @Test func onlyAConfirmedSessionTakesNotes() {
        let declined = request.declining(at: Self.start - .day)
        let calledOff = session.cancelling(by: .booker)
        let expired = request.read(by: .coach, now: Self.end)

        for booking in [request, expired, declined, calledOff] {
            #expect(content(booking, .coach) == .nothing, "\(booking.status)")
            #expect(content(booking, .booker) == .nothing, "\(booking.status)")
        }
        #expect(expired.status == .expired && calledOff.status == .cancelled && declined.status == .declined)
        #expect(content(session.read(by: .coach, now: Self.end), .coach) == .invitation, "as the coach reads it")
    }

    @Test func bothSidesReadTheNotesAndOnlyTheCoachEditsThem() throws {
        let notes = try #require(noted.notes)

        #expect(content(noted, .coach) == .notes(notes, canEdit: true))
        #expect(content(noted, .booker) == .notes(notes, canEdit: false))
        #expect(content(noted, .unknown("operator")) == .notes(notes, canEdit: false))
        #expect(notes.summary == "Serve toss" && notes.homework == "Fifty tosses a day" && notes.updatedAt == nil)
    }

    /// The backend took the notes once the session was over: a device whose clock is behind still shows them,
    /// and offers no edit the backend would refuse by that clock.
    @Test func notesTheBookingCarriesAreShownWhateverTheDevicesClockSays() throws {
        let notes = try #require(noted.notes)

        #expect(content(noted, .coach, at: Self.end - .minute) == .notes(notes, canEdit: false))
        #expect(content(noted, .booker, at: Self.start - .day) == .notes(notes, canEdit: false))
    }

    /// With the account of the person who booked gone the backend takes no notes about them: the ones that
    /// stand are read without "Edit", and where there are none nothing is offered, not even the invitation.
    @Test func withTheBookersAccountGoneTheNotesAreOnlyReadAndNoneAreInvited() throws {
        let gone = try session.withBookerGone()
        let notedGone = try noted.withBookerGone()
        let notes = try #require(notedGone.notes)
        let standing = try #require(noted.notes)

        #expect(gone.isBookerDeleted && notedGone.isBookerDeleted && notes.summary == "Serve toss")
        #expect(content(gone, .coach) == .nothing && content(gone, .coach, at: Self.end + 30 * .day) == .nothing)
        #expect(content(notedGone, .coach, at: Self.end + .day) == .notes(notes, canEdit: false))
        #expect(content(notedGone, .booker) == .notes(notes, canEdit: false))
        #expect(content(session, .coach) == .invitation && content(noted, .coach) == .notes(standing, canEdit: true),
                "the same session while that account is there")
    }

    /// A save's answer is drawn until the page's own copy carries those notes; from then on the page's counts.
    @Test func theSavesAnswerStandsInUntilThePageHasCaughtUp() {
        let edited = noted.writingNotes(SessionNotesDraft(summary: "Serve toss, higher"), at: Self.end + .day)
        let firstWrite = SessionNotesWrite(answer: noted, replaced: nil)
        let edit = SessionNotesWrite(answer: edited, replaced: noted.notes)

        #expect(session.holdingLatestNotes(against: nil) == session)
        #expect(session.holdingLatestNotes(against: firstWrite) == noted, "the page has not read the notes yet")
        #expect(noted.holdingLatestNotes(against: edit) == edited, "nor the edit")
        #expect(session.holdingLatestNotes(against: edit) == edited, "nor anything of them")
        #expect(noted.holdingLatestNotes(against: firstWrite) == noted)
        #expect(edited.holdingLatestNotes(against: firstWrite) == edited, "the page read notes changed since the save")
    }

    /// The page's copy counts whenever it shows the same of the notes as the answer, with whatever else it has
    /// read since: here a proposal the answer knows nothing of.
    @Test func aPageThatShowsTheSameNotesIsDrawnFromItsOwnCopy() {
        let moved = noted.proposed()
        let bareMoved = session.proposed()

        #expect(moved.holdingLatestNotes(against: SessionNotesWrite(answer: noted, replaced: nil)) == moved)
        #expect(bareMoved.holdingLatestNotes(against: SessionNotesWrite(answer: session, replaced: noted.notes)) == bareMoved)
    }

    /// A removal's answer is drawn at once: the page's copy still carries the notes that were taken down, or
    /// older ones, until it reads the booking again, and neither is put back.
    @Test func aRemovalIsDrawnAtOnceAndNoOlderCopyPutsTheNotesBack() {
        let edited = noted.writingNotes(SessionNotesDraft(summary: "Serve toss, higher"), at: Self.end + .day)
        let removal = SessionNotesWrite(answer: edited.removingNotes(), replaced: edited.notes)

        #expect(edited.holdingLatestNotes(against: removal) == removal.answer, "the page still shows what was removed")
        #expect(noted.holdingLatestNotes(against: removal) == removal.answer, "or the words before their edit")
        #expect(session.holdingLatestNotes(against: removal) == session, "a page without notes shows the same")
        #expect(content(edited.holdingLatestNotes(against: removal), .coach) == .invitation, "the coach may write again")
        #expect(content(edited.holdingLatestNotes(against: removal), .booker) == .nothing)
    }

    /// Notes written elsewhere after the removal are later than the ones it took down: the page that reads them
    /// shows them. A removal that took down nothing the sheet knew of hides nothing.
    @Test func notesWrittenAfterARemovalAreNotHiddenByIt() {
        let removal = SessionNotesWrite(answer: session, replaced: noted.notes)
        let rewritten = session.writingNotes(SessionNotesDraft(summary: "Volleys"), at: Self.end + 2 * .day)

        #expect(rewritten.holdingLatestNotes(against: removal) == rewritten)
        #expect(noted.holdingLatestNotes(against: SessionNotesWrite(answer: session, replaced: nil)) == noted)
    }

    /// Save, then remove, while the page's reads trail behind: the read sent before the save, the one behind
    /// the save and the one behind the removal arrive in turn, and the invitation stands throughout.
    @Test func aSaveThenARemovalOutlastTheReadsThatTrailThem() {
        let removal = SessionNotesWrite(answer: session, replaced: noted.notes)

        for page in [session, noted, session] {
            #expect(content(page.holdingLatestNotes(against: removal), .coach) == .invitation, "\(page.notes != nil)")
        }
    }

    /// Remove, then write again, while the page's reads trail behind: its copy with the removed notes and the
    /// one without any are both older than the new notes, also when those were written within the same second.
    @Test func notesWrittenAgainAfterARemovalOutlastTheOlderCopies() throws {
        let rewritten = session.writingNotes(SessionNotesDraft(summary: "Volleys"), at: Self.end + 2 * .day)
        let again = SessionNotesWrite(answer: rewritten, replaced: nil)
        let notes = try #require(rewritten.notes)

        for page in [noted, session, rewritten] {
            #expect(content(page.holdingLatestNotes(against: again), .coach) == .notes(notes, canEdit: true))
        }
        #expect(notes.updatedAt == nil, "first notes once more")

        let atOnce = session.writingNotes(SessionNotesDraft(summary: "Volleys"), at: Self.end + .hour)
        let sameSecond = SessionNotesWrite(answer: atOnce, replaced: nil)
        #expect(noted.notes?.changedAt == atOnce.notes?.changedAt && noted.notes != atOnce.notes)
        #expect(noted.holdingLatestNotes(against: sameSecond) == atOnce, "the sheet's own write is the later word")
    }

    /// The answer of a save is let go once the page carries those notes or later ones; before that, and after a
    /// removal, a page without notes proves nothing, since it may date from before they were written.
    @Test func aSaveIsCaughtUpWithOnceThePageCarriesItsNotesOrLaterOnes() {
        let edited = noted.writingNotes(SessionNotesDraft(summary: "Serve toss, higher"), at: Self.end + .day)
        let save = SessionNotesWrite(answer: noted, replaced: nil)
        let removal = SessionNotesWrite(answer: session, replaced: noted.notes)
        let atOnce = session.writingNotes(SessionNotesDraft(summary: "Volleys"), at: Self.end + .hour)

        #expect(save.isReached(by: noted) && save.isReached(by: edited))
        #expect(!save.isReached(by: session), "the page has yet to read them")
        #expect(!SessionNotesWrite(answer: edited, replaced: noted.notes).isReached(by: noted), "older notes")
        #expect(!save.isReached(by: atOnce), "other words of the same second are not known to be later")
        #expect(!removal.isReached(by: session) && !removal.isReached(by: noted))
    }

    @Test func theAnswerOfAnotherBookingsWriteIsNotDrawn() {
        let other = Booking.fixture(id: "b00c1e00-0000-4000-8000-000000000009", startsAt: Self.start)
            .approving(at: Self.start - .day)
            .writingNotes(Self.draft, at: Self.end + .hour)
        let save = SessionNotesWrite(answer: other, replaced: nil)
        let removal = SessionNotesWrite(answer: other.removingNotes(), replaced: other.notes)

        #expect(session.holdingLatestNotes(against: save) == session && !save.isReached(by: noted))
        #expect(noted.holdingLatestNotes(against: removal) == noted)
    }

    /// The moment the notes last changed is what two copies are compared by.
    @Test func notesChangeWhenTheyAreWrittenAndAgainAtAnEdit() throws {
        let written = try #require(noted.notes)
        let edited = try #require(noted.writingNotes(Self.draft, at: Self.end + .day).notes)

        #expect(written.changedAt == Self.end + .hour)
        #expect(edited.changedAt == Self.end + .day && edited.writtenAt == written.writtenAt)
    }
}
