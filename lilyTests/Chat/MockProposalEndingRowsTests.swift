import Foundation
import Testing
@testable import lily

/// How a proposal's story ends in a mock conversation: taken back by the caller who made it, gone with the
/// booking's own answer or cancellation, or taken by the other side of a request, which is then confirmed by
/// that row alone. One that was answered or taken back is told in full whenever the conversation is first read;
/// one that went with the booking is told only where the conversation was read while it stood.
@MainActor
struct MockProposalEndingRowsTests {
    private static let caller = TestFixtures.user.id
    private static let marta = MockCoachFixtures.martaID
    private static let mia = MockCoachFixtures.personID("Mia")
    private static let piotr = MockCoachFixtures.personID("Piotr")
    private static let monday = CoachTime.instant("2026-12-07", "18:00")
    private static let thursday = CoachTime.instant("2026-12-10", "16:00")

    /// What a row is, in a word: `request`, or the event of an update.
    private func names(_ rows: [ChatMessage]) -> [String] {
        rows.map { $0.kind == .bookingRequested ? "request" : $0.booking?.event?.wireName ?? "?" }
    }

    /// The coach proposes another time for Mia's session and takes it back: both are the coach's rows, the
    /// second saying the proposed time the session will not move to. The same time proposed again is told again.
    @Test func aProposalTheCallerMakesAndTakesBackIsTwoRowsOfTheirs() async throws {
        let talk = MockConversations(callerIsCoach: true)
        let mock = talk.world.mock
        let session = try #require(mock.storedBookings[MockCoachFixtures.miaSessionID])
        let confirmed = try await talk.rows(with: Self.mia)
        #expect(names(confirmed) == ["request", "approved"])

        _ = try await mock.propose(id: session.id, startsAt: Self.monday)
        let proposed = try await talk.rows(with: Self.mia)
        #expect(names(proposed) == ["request", "approved", "time_proposed"])
        #expect(proposed.last?.senderUserId == Self.caller && proposed.last?.sentAt == talk.world.clock.now)
        #expect(proposed.last?.booking?.proposedStartsAt == Self.monday && proposed.last?.booking?.startsAt == session.startsAt)

        _ = try await mock.withdrawProposal(id: session.id)
        let withdrawn = try await talk.rows(with: Self.mia)
        #expect(names(withdrawn) == ["request", "approved", "time_proposed", "time_withdrawn"])
        #expect(withdrawn.last?.senderUserId == Self.caller && withdrawn.last?.booking?.startsAt == session.startsAt)
        #expect(withdrawn.last?.booking?.proposedStartsAt == Self.monday && withdrawn.last?.booking?.place == nil)
        #expect(try await talk.rows(with: Self.mia) == withdrawn, "once")

        _ = try await mock.propose(id: session.id, startsAt: Self.monday)
        let again = try await talk.rows(with: Self.mia)
        #expect(names(again) == names(withdrawn) + ["time_proposed"] && Array(again.prefix(withdrawn.count)) == withdrawn)
    }

    /// A conversation first read after the coach made a proposal and took it back carries both rows, the
    /// coach's own; a second proposal of the same time that went the same way is told beside the first.
    @Test func aWithdrawnTimeTheConversationNeverShowedGetsBothRows() async throws {
        let talk = MockConversations(callerIsCoach: true)
        let mock = talk.world.mock
        let session = try #require(mock.storedBookings[MockCoachFixtures.miaSessionID])
        _ = try await mock.propose(id: session.id, startsAt: Self.monday)
        _ = try await mock.withdrawProposal(id: session.id)

        let rows = try await talk.rows(with: Self.mia)
        #expect(names(rows) == ["request", "approved", "time_proposed", "time_withdrawn"])
        #expect(rows.suffix(2).allSatisfy { $0.senderUserId == Self.caller && $0.booking?.proposedStartsAt == Self.monday })
        #expect(rows.suffix(2).allSatisfy { $0.booking?.startsAt == session.startsAt && $0.booking?.place == nil })
        #expect(try await talk.rows(with: Self.mia) == rows, "once")

        _ = try await mock.propose(id: session.id, startsAt: Self.monday)
        _ = try await mock.withdrawProposal(id: session.id)
        let twice = try await talk.rows(with: Self.mia)
        #expect(names(twice) == names(rows) + ["time_proposed", "time_withdrawn"], "each proposal is told once, its own")
        #expect(Array(twice.prefix(rows.count)) == rows)
    }

    /// A cancellation takes a standing proposal with it and is the only row it leaves; so does the coach's
    /// approval of a request at its own time.
    @Test func aProposalThatEndedWithTheBookingsOwnRowHasNoRowOfItsOwn() async throws {
        let talk = MockConversations()
        let before = try await talk.rows(with: Self.marta)
        _ = try await talk.world.mock.cancel(id: MockCoachFixtures.callerNewTimeBookingID)
        let cancelled = try await talk.rows(with: Self.marta)
        #expect(names(cancelled) == names(before) + ["cancelled"])
        #expect(cancelled.last?.booking?.bookingId == MockCoachFixtures.callerNewTimeBookingID)
        #expect(try await talk.rows(with: Self.marta) == cancelled)

        let coaching = MockConversations(callerIsCoach: true)
        let request = MockCoachFixtures.piotrRequestID
        coaching.world.plant(Self.thursday, by: .coach, on: request)
        let asked = try await coaching.rows(with: Self.piotr)
        #expect(names(asked).suffix(2) == ["request", "time_proposed"] && asked.last?.senderUserId == Self.caller)
        _ = try await coaching.world.mock.approve(id: request, message: nil)
        let approved = try await coaching.rows(with: Self.piotr)
        #expect(names(approved) == names(asked) + ["approved"], "approved at the time that was asked for")
        #expect(approved.last?.booking?.startsAt == asked.last?.booking?.startsAt)
        #expect(try await coaching.rows(with: Self.piotr) == approved)
    }

    /// The world keeps no word of a proposal that went with the booking's own cancellation or answer, so a
    /// conversation first read after that tells nothing of it, where the backend's keeps the `time_proposed`
    /// row it posted. A known gap of the mock: a world that remembers such a proposal changes this test.
    @Test func aProposalThatWentWithTheBookingBeforeTheFirstReadIsNotTold() async throws {
        let talk = MockConversations()
        let session = MockCoachFixtures.callerNewTimeBookingID
        _ = try await talk.world.mock.cancel(id: session)
        let cancelled = try await talk.rows(with: Self.marta).filter { $0.booking?.bookingId == session }
        #expect(names(cancelled) == ["request", "approved", "cancelled"])

        let coaching = MockConversations(callerIsCoach: true)
        let request = MockCoachFixtures.piotrRequestID
        coaching.world.plant(Self.thursday, by: .coach, on: request)
        _ = try await coaching.world.mock.approve(id: request, message: nil)
        let approved = try await coaching.rows(with: Self.piotr).filter { $0.booking?.bookingId == request }
        #expect(names(approved) == ["request", "approved"])
    }

    /// Marta proposes another time for the caller's request and the caller takes it: that row confirms the
    /// session at the new time, and no approval is told beside it, on this read or a later one.
    @Test func aRequestConfirmedByTakingTheProposedTimeHasNoApprovalRow() async throws {
        let talk = MockConversations()
        let request = MockCoachFixtures.callerPendingBookingID
        talk.world.plant(Self.thursday, by: .coach, on: request)
        let before = try await talk.rows(with: Self.marta)
        #expect(names(before).suffix(2) == ["request", "time_proposed"] && before.last?.senderUserId == Self.marta)
        #expect(before.last?.booking?.bookingId == request && before.last?.booking?.proposedStartsAt == Self.thursday)

        let confirmed = try await talk.world.mock.acceptProposal(id: request)
        #expect(confirmed.status == .approved, "the premise: taking the time is the approval")
        let after = try await talk.rows(with: Self.marta)
        #expect(names(after) == names(before) + ["time_accepted"])
        #expect(after.last?.senderUserId == Self.caller && after.last?.booking?.startsAt == Self.thursday)
        #expect(after.last?.booking?.place == confirmed.place, "where the two meet, as an approval's row says it")
        #expect(!after.contains { $0.booking?.bookingId == request && $0.booking?.event == .approved })
        #expect(try await talk.rows(with: Self.marta) == after, "nor on a later read")
    }

    /// A conversation first read after the caller took Marta's time for their request tells the same: the
    /// request for the hour that was asked, her proposal, the caller's row that confirms the new time, and no
    /// approval beside it.
    @Test func aRequestConfirmedBeforeTheConversationWasReadTellsTheSame() async throws {
        let talk = MockConversations()
        let request = MockCoachFixtures.callerPendingBookingID
        let asked = try #require(talk.world.mock.storedBookings[request])
        talk.world.plant(Self.thursday, by: .coach, on: request)
        _ = try await talk.world.mock.acceptProposal(id: request)

        let rows = try await talk.rows(with: Self.marta).filter { $0.booking?.bookingId == request }
        #expect(names(rows) == ["request", "time_proposed", "time_accepted"], "no approval beside the accepted time")
        #expect(rows.map(\.senderUserId) == [Self.caller, Self.marta, Self.caller])
        #expect(rows.map(\.booking?.startsAt) == [asked.startsAt, asked.startsAt, Self.thursday])
        #expect(rows[1].booking?.proposedStartsAt == Self.thursday && rows[2].booking?.place == asked.place)
        let later = try await talk.rows(with: Self.marta).filter { $0.booking?.bookingId == request }
        #expect(later == rows, "once")
    }
}
