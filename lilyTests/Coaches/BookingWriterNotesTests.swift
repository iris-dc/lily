import Foundation
import Testing
@testable import lily

/// The coach's notes through the booking writer: saved as every booking write is made, told to the screens behind,
/// and never put into the log.
@MainActor
struct BookingWriterNotesTests {
    private static let draft = SessionNotesDraft(summary: "  We worked on the serve toss. ", homework: "Fifty tosses a day.")

    private let harness = CoachHarness()
    private var writer: BookingWriter { harness.writer }
    private var repository: FakeBookingRepository { harness.bookings }
    private var logger: SpyLogger { harness.logger }
    private var presentedError: AppError? { harness.errorCenter.current?.error }

    /// A confirmed session someone booked with the test user as their coach, stored as the backend holds it.
    @discardableResult
    private func seedCoached(_ id: String = "c1") -> Booking {
        let request = Booking.fixture(id: id, coach: .fixture(id: TestFixtures.user.id), bookerId: "u-piotr", bookerName: "Piotr")
        let session = request.approving(at: request.createdAt)
        repository.stored[id] = session
        return session
    }

    @Test func theNotesAreSavedTrimmedAndTheSiblingsAreTold() async throws {
        let session = seedCoached()

        let noted = try #require(await writer.saveNotes(session, Self.draft))

        #expect(noted.notes?.summary == "We worked on the serve toss." && noted.notes?.homework == "Fifty tosses a day.")
        #expect(noted.notes?.updatedAt == nil && repository.sessionChanges == [.noted(id: "c1", Self.draft)])
        #expect(harness.myBookings.bookings.isEmpty && harness.changes.version == 1 && presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Notes of booking c1 written") == 1)
    }

    /// An edit replaces both parts and is logged as one; what was written is never in a log line.
    @Test func anEditIsLoggedAsOneAndTheWordsNeverAre() async throws {
        let noted = try #require(await writer.saveNotes(seedCoached(), Self.draft))
        let edit = SessionNotesDraft(summary: "Serve toss, higher")

        let edited = try #require(await writer.saveNotes(noted, edit))

        #expect(edited.notes?.summary == "Serve toss, higher" && edited.notes?.homework == nil)
        #expect(edited.notes?.writtenAt == noted.notes?.writtenAt && edited.notes?.updatedAt != nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Notes of booking c1 edited") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Notes of booking c1 written") == 1)
        #expect(!logger.entries.contains { $0.message.contains("toss") }, "ids only: the notes are not for the log")
    }

    @Test func aSaveThatLostARaceIsSentAgainOnce() async {
        let session = seedCoached()
        repository.transientErrors = [.tryAgain]

        #expect(await writer.saveNotes(session, Self.draft)?.notes != nil)
        #expect(repository.sessionChanges.count == 2 && presentedError == nil)
    }

    /// The backend commits before it answers: a save whose answer was lost is read off the booking, which
    /// carries the draft's words or does not.
    @Test func aSaveWhoseAnswerWasLostIsReadOffTheBooking() async throws {
        let session = seedCoached()
        repository.lostAnswerError = AppError.bookingActionFailed

        let noted = try #require(await writer.saveNotes(session, Self.draft))
        #expect(noted.notes?.summary == "We worked on the serve toss." && repository.lookedUpIDs == ["c1"])
        #expect(presentedError == nil && logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 1)

        repository.writeError = AppError.network
        #expect(await writer.saveNotes(seedCoached("c2"), Self.draft) == nil, "the read-back shows no notes")
        #expect(presentedError == .network && repository.stored["c2"]?.notes == nil)
    }

    /// An edit whose answer was lost and that did not land: the booking still carries the earlier words.
    @Test func earlierNotesAreNotTakenForTheEdit() async throws {
        let noted = try #require(await writer.saveNotes(seedCoached(), Self.draft))
        repository.writeError = AppError.network

        #expect(await writer.saveNotes(noted, SessionNotesDraft(summary: "Serve toss, higher")) == nil)
        #expect(presentedError == .network && repository.stored["c1"]?.notes == noted.notes)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "edited") == 0)
    }

    /// A session that has not ended after all is news of the booking: reported, logged as a state the sheet
    /// expects, and read back. One write too many says nothing about the booking.
    @Test func aRefusedSaveIsReportedAndOnlyNewsOfTheBookingIsReadBack() async {
        let session = seedCoached()
        repository.writeError = AppError.bookingNotEnded

        #expect(await writer.saveNotes(session, Self.draft) == nil)
        #expect(presentedError == .bookingNotEnded && repository.lookedUpIDs == ["c1"] && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Saving the notes of booking c1 failed") == 1)

        repository.writeError = AppError.rateLimited(retryAfter: 60)
        #expect(await writer.saveNotes(session, Self.draft) == nil)
        #expect(presentedError == .rateLimited(retryAfter: 60) && repository.lookedUpIDs == ["c1"])
        #expect(harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .error) == 0)
        #expect(repository.stored["c1"]?.notes == nil)
    }

    /// The coach takes the notes down: the booking answers without them, the screens behind are told, and the
    /// log names the booking alone.
    @Test func theNotesAreRemovedAndTheSiblingsAreTold() async throws {
        let noted = try #require(await writer.saveNotes(seedCoached(), Self.draft))

        let bare = try #require(await writer.removeNotes(noted))

        #expect(bare.notes == nil && repository.stored["c1"]?.notes == nil && presentedError == nil)
        #expect(repository.sessionChanges == [.noted(id: "c1", Self.draft), .removedNotes(id: "c1")])
        #expect(harness.myBookings.bookings.isEmpty && harness.changes.version == 2, "one change for each write")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Notes of booking c1 removed") == 1)
        #expect(!logger.entries.contains { $0.message.contains("toss") }, "ids only: the notes are not for the log")
    }

    /// A removal is run as every booking write is: a lost race is sent again once, a lost answer is read off
    /// the booking, which carries no notes or still does, and a refusal is reported.
    @Test func aRemovalIsRepeatedReadBackAndReportedAsEveryWriteIs() async throws {
        let noted = try #require(await writer.saveNotes(seedCoached(), Self.draft))
        repository.transientErrors = [.tryAgain]
        repository.lostAnswerError = AppError.bookingActionFailed

        let bare = try #require(await writer.removeNotes(noted))
        #expect(bare.notes == nil && repository.lookedUpIDs == ["c1"] && presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "lost a race") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Removing the notes of booking c1 landed despite") == 1)

        let other = try #require(await writer.saveNotes(seedCoached("c2"), Self.draft))
        repository.writeError = AppError.network
        #expect(await writer.removeNotes(other) == nil, "the read-back shows the notes still there")
        #expect(presentedError == .network && repository.stored["c2"]?.notes == other.notes)

        repository.writeError = AppError.notYourBooking
        #expect(await writer.removeNotes(other) == nil)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Removing the notes of booking c2 failed") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "removed") == 1, "the one that landed")
    }

    /// What `WriteGate` logs at warning and what earns a read-back: the three refusals of a new time and of
    /// the notes are states of the booking, and each says the screen was behind.
    @Test func theNewRefusalsAreExpectedAndSayTheBookingMoved() {
        for refusal in [AppError.proposalExists, .proposalNotFound, .bookingNotEnded] {
            #expect(refusal.isBookingRefusal && refusal.saysTheBookingMoved, "\(refusal)")
        }
        #expect(AppError.slotUnavailable.isBookingRefusal && !AppError.slotUnavailable.saysTheBookingMoved)
    }
}
