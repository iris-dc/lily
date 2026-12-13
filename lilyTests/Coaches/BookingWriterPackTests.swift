import Foundation
import Testing
@testable import lily

/// A session taken from a pack through the booking writer: the pack travels with the request, and a pack that
/// cannot give the session is a state the screen shows, after which the caller's packs are read again.
@MainActor
struct BookingWriterPackTests {
    private let harness = CoachHarness()
    private var writer: BookingWriter { harness.writer }
    private var repository: FakeBookingRepository { harness.bookings }
    private var logger: SpyLogger { harness.logger }

    @Test func theRequestCarriesItsPackToTheBoundary() async {
        var request = BookingRequest.fixture()
        request.packID = "p1"

        #expect(await writer.request(request) != nil)
        #expect(repository.requests.map(\.packID) == ["p1"] && harness.errorCenter.current == nil)
        #expect(BookingRequestPayload(request: request).packId == "p1")
    }

    /// The pack is gone, was closed or has nothing left: reported at warning, never looked up, and the change
    /// counter moves, which the caller's packs reload on.
    @Test func aPackThatCannotGiveTheSessionIsReportedAndThePacksGoStale() async {
        var request = BookingRequest.fixture()
        request.packID = "p1"
        let refusals = [AppError.packNotFound, .packNotActive, .packExhausted]

        for refusal in refusals {
            repository.writeError = refusal
            #expect(await writer.request(request) == nil)
            #expect(harness.errorCenter.current?.error == refusal, "\(refusal)")
        }
        #expect(harness.changes.version == 3 && repository.lookedUpIDs.isEmpty && harness.myBookings.bookings.isEmpty)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Create failed for booking") == 3)
        #expect(logger.messages(in: .coaches, at: .error).isEmpty)
    }

    /// The loser of a race for a pack's last session is sent again once, and then told there is none left.
    @Test func theLoserOfARaceForTheLastSessionIsToldThereIsNoneLeft() async {
        var request = BookingRequest.fixture()
        request.packID = "p1"
        repository.transientErrors = [.tryAgain, .packExhausted]

        #expect(await writer.request(request) == nil)
        #expect(repository.requests.count == 2 && harness.errorCenter.current?.error == .packExhausted)
        #expect(harness.changes.version == 1)
    }

    /// The pack's refusals of a session are refusals the screen expects, and no news of any booking.
    @Test func thePacksRefusalsOfASessionAreExpected() {
        for refusal in [AppError.packNotFound, .packNotActive, .packExhausted] {
            #expect(refusal.isBookingRefusal && !refusal.saysTheBookingMoved, "\(refusal)")
        }
        for other in [AppError.packNotPending, .packIDReused, .tooManyPackRequests, .offerHasPacks, .packActionFailed] {
            #expect(!other.isBookingRefusal, "\(other) is no answer to a booking write")
        }
    }

    /// The frame the booking writer shares with the pack writer keeps its promises: the answer only when the
    /// write landed, what was read back kept either way, and nothing for a guest.
    @Test func theSharedFrameAnswersOnlyAWriteThatLanded() async {
        let errorCenter = harness.errorCenter
        let gate = WriteGate(category: .coaches, logger: logger, tryAgainDelay: .zero, report: { errorCenter.report($0) })
        var kept: [String] = []
        let frame = AnsweredWrite<String>(
            gate: gate,
            identity: harness.identity,
            logger: logger,
            readBack: { [logger] onFresh in
                LostAnswer(category: .coaches,
                           logger: logger,
                           leavesOutcomeUnknown: { $0 == .network },
                           refetch: { "read back" },
                           apply: onFresh)
            },
            keep: { item, userID in kept.append("\(item) for \(userID)") })

        let answered = await frame.run("Writing w1", landedWhen: { _ in true }, { "answered" })
        let found = await frame.run("Writing w2", landedWhen: { $0 == "read back" }, { throw AppError.network })
        let missed = await frame.run("Writing w3", landedWhen: { _ in false }, { throw AppError.network })
        let refused = await frame.run("Writing w4", landedWhen: { _ in true }, { throw AppError.unknown })

        #expect(answered == "answered" && found == "read back" && missed == nil && refused == nil)
        let caller = TestFixtures.user.id
        #expect(kept == ["answered for \(caller)", "read back for \(caller)", "read back for \(caller)"])
        #expect(errorCenter.current?.error == .unknown)

        harness.identity.currentUserID = nil
        let guest = await frame.run("Writing w5", landedWhen: { _ in true }, { "answered" })
        #expect(guest == nil && kept.count == 3)
    }
}
