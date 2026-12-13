import Foundation
import Testing
@testable import lily

/// A finished session's notes through the composition root, on the mock world: the coach's sheet writes them for
/// a session they coached and removes them again, the person who booked reads the seeded ones, and a refusal is
/// told on the shared popup.
@MainActor
struct SessionNotesCompositionTests {
    /// Piotr's lesson of two weeks ago has no notes: the coach is offered the sheet, its save answers the notes
    /// the section draws at once, and the session's page reads them behind the change the writer recorded.
    @Test func theCoachWritesTheNotesOfAFinishedSessionAndItsPageReadsThem() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let id = MockCoachFixtures.piotrFinishedSessionID
        let page = dependencies.makeSessionPageViewModel(for: SessionDestination(bookingID: id, role: .coach))
        await page.loadIfStale()
        let session = try #require(page.booking)
        #expect(page.role == .coach && session.notes == nil)
        #expect(SessionNotesContent(booking: session, role: .coach, now: .now) == .invitation)

        let written = Recorded<SessionNotesWrite>()
        let sheet = dependencies.makeSessionNotesViewModel(for: session, onWritten: written.record)
        sheet.draft = SessionNotesDraft(summary: " Serve toss ", homework: "Fifty tosses a day")
        await sheet.submit()

        let write = try #require(written.values.first)
        let notes = try #require(write.answer.notes)
        #expect(sheet.isDone && dependencies.errorCenter.current == nil)
        #expect(notes.summary == "Serve toss" && notes.homework == "Fifty tosses a day" && notes.updatedAt == nil)
        let drawn = session.holdingLatestNotes(against: write)
        #expect(SessionNotesContent(booking: drawn, role: .coach, now: .now) == .notes(notes, canEdit: true))

        await page.loadIfStale()
        let read = try #require(page.booking)
        #expect(read.notes == notes && write.isReached(by: read), "the page reads the booking again behind the save")
    }

    /// The coach removes the notes they wrote: the sheet opened on them asks first, the removal answers the
    /// booking without them, and the invitation stands again whichever copy the page still holds, the one from
    /// before the save or the one with the notes, and once it has read the booking behind the removal.
    @Test func theCoachRemovesTheNotesAndTheInvitationStandsAgain() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let id = MockCoachFixtures.piotrFinishedSessionID
        let page = dependencies.makeSessionPageViewModel(for: SessionDestination(bookingID: id, role: .coach))
        await page.loadIfStale()
        let session = try #require(page.booking)
        let written = Recorded<SessionNotesWrite>()
        let first = dependencies.makeSessionNotesViewModel(for: session, onWritten: written.record)
        first.draft.summary = "Serve toss"
        await first.submit()
        let noted = try #require(written.values.last).answer

        let edit = dependencies.makeSessionNotesViewModel(for: noted, onWritten: written.record)
        edit.askToRemove()
        #expect(edit.removalAsked == noted.notes && noted.notes != nil, "the question waits for the coach's word")
        await edit.remove()

        let removal = try #require(written.values.last)
        #expect(edit.isDone && removal.answer.notes == nil && removal.replaced == noted.notes)
        #expect(dependencies.errorCenter.current == nil && written.values.count == 2)
        for held in [session, noted] {
            let drawn = held.holdingLatestNotes(against: removal)
            #expect(SessionNotesContent(booking: drawn, role: .coach, now: .now) == .invitation, "\(held.notes != nil)")
        }

        await page.loadIfStale()
        let read = try #require(page.booking)
        #expect(read.notes == nil, "the page reads the booking again behind the removal")
        #expect(SessionNotesContent(booking: read.holdingLatestNotes(against: removal), role: .coach, now: .now) == .invitation)
    }

    /// Notes written again after a removal are first notes once more, and the copies the page may still hold
    /// from before, with the removed notes or without any, do not take their place.
    @Test func notesWrittenAgainAfterARemovalAreDrawnOverThePagesOlderCopies() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let session = try await dependencies.bookingRepository.booking(id: MockCoachFixtures.piotrFinishedSessionID)
        let written = Recorded<SessionNotesWrite>()
        let first = dependencies.makeSessionNotesViewModel(for: session, onWritten: written.record)
        first.draft.summary = "Serve toss"
        await first.submit()
        let noted = try #require(written.values.last).answer
        await dependencies.makeSessionNotesViewModel(for: noted, onWritten: written.record).remove()
        let bare = try #require(written.values.last).answer

        let again = dependencies.makeSessionNotesViewModel(for: bare, onWritten: written.record)
        #expect(bare.notes == nil && !again.isEdit && !again.canRemove)
        again.draft.summary = "Volleys"
        await again.submit()

        let rewritten = try #require(written.values.last)
        let notes = try #require(rewritten.answer.notes)
        #expect(written.values.count == 3 && rewritten.replaced == nil)
        #expect(notes.summary == "Volleys" && notes.updatedAt == nil && dependencies.errorCenter.current == nil)
        for held in [noted, bare] {
            let drawn = held.holdingLatestNotes(against: rewritten)
            #expect(SessionNotesContent(booking: drawn, role: .coach, now: .now) == .notes(notes, canEdit: true))
        }
    }

    /// The caller's session with Marta of six days ago carries her notes and homework; yesterday's carries none.
    @Test func thePersonWhoBookedReadsTheSeededNotesAndIsOfferedNoWayToWrite() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let session = try #require(dependencies.myBookings.booking(id: MockCoachFixtures.callerNotedBookingID))
        let bare = try #require(dependencies.myBookings.booking(id: MockCoachFixtures.callerFinishedBookingID))
        let notes = try #require(session.notes)

        #expect(notes.summary == MockCoachFixtures.notesSummary && notes.homework == MockCoachFixtures.notesHomework)
        #expect(SessionNotesContent(booking: session, role: .booker, now: .now) == .notes(notes, canEdit: false))
        #expect(SessionNotesContent(booking: bare, role: .booker, now: .now) == .nothing)
    }

    /// The section offers no sheet for a session still ahead; one that is asked to save anyway is refused by the
    /// backend's clock, which the shared popup says, and keeps what was written.
    @Test func aSaveTheBackendRefusesIsToldOnTheSharedPopupAndKeepsTheSheet() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let ahead = try await dependencies.bookingRepository.booking(id: MockCoachFixtures.miaSessionID)
        #expect(SessionNotesContent(booking: ahead, role: .coach, now: .now) == .nothing)

        let sheet = dependencies.makeSessionNotesViewModel(for: ahead) { _ in }
        sheet.draft.summary = "Serve toss"
        await sheet.submit()

        #expect(!sheet.isDone && sheet.draft.summary == "Serve toss")
        #expect(dependencies.errorCenter.current?.error == .bookingNotEnded)
    }

    /// A removal by anyone but the coach is refused: the popup says so, the sheet stays, the notes stand.
    @Test func aRemovalTheBackendRefusesIsToldOnTheSharedPopupAndKeepsTheNotes() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let id = MockCoachFixtures.callerNotedBookingID
        let noted = try await dependencies.bookingRepository.booking(id: id)
        let written = Recorded<SessionNotesWrite>()

        let sheet = dependencies.makeSessionNotesViewModel(for: noted, onWritten: written.record)
        await sheet.remove()

        let stored = try await dependencies.bookingRepository.booking(id: id)
        #expect(!sheet.isDone && written.values.isEmpty && noted.notes != nil)
        #expect(dependencies.errorCenter.current?.error == .notYourBooking && stored.notes == noted.notes)
    }
}
