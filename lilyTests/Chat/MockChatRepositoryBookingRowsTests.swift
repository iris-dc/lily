import Foundation
import Testing
@testable import lily

/// The rows a mock conversation carries for the sessions between its two people, as the backend posts them: the
/// request as the booker, then what became of it as whoever acted (the coach's approval with the place, then the
/// coach's invitation as an ordinary message, a decline, a cancellation by either side), each once and in order.
/// The rows of a new time and of the notes are `MockChatRepositorySessionChangeRowsTests`.
@MainActor
struct MockChatRepositoryBookingRowsTests {
    private static let now = Date(timeIntervalSince1970: 1_800_000_000)
    private static let caller = "mock-apple"
    private static let invitationPrefix = "invitation-"

    private let identity = FakeIdentityProvider(currentUserID: Self.caller)
    private let logger = SpyLogger()
    private let groups: MockGroupRepository

    init() {
        groups = MockGroupRepository(identity: identity, logger: logger, now: { Self.now })
    }

    private func makeWorld(callerIsCoach: Bool = false) -> MockCoachRepository {
        MockCoachRepository(identity: identity, logger: logger, callerIsCoach: callerIsCoach, now: { Self.now })
    }

    private func makeChat(_ world: MockCoachRepository?) -> MockChatRepository {
        MockChatRepository(groups: groups,
                           transport: MockRealtimeTransport(logger: logger),
                           identity: identity,
                           logger: logger,
                           attachments: MockAttachmentStore(),
                           autoReplies: false,
                           bookings: world,
                           now: { Self.now })
    }

    /// A conversation as a read leaves it: every row, and the ones a booking put there.
    private typealias Conversation = (all: [ChatMessage], rows: [ChatMessage])

    private func thread(with userID: String, in chat: MockChatRepository) async throws -> Conversation {
        let conversation = groups.startDirect(with: userID, name: "Someone")
        let all = try await chat.room(conversation.id).1
        let rows = all.filter { $0.booking != nil || $0.clientMessageId?.hasPrefix(Self.invitationPrefix) == true }
        return (all, rows)
    }

    /// What a row is, in a word: `request`, the event of an update, or `invitation`.
    private func names(_ rows: [ChatMessage]) -> [String] {
        rows.map { row in
            if row.kind == .bookingRequested { return "request" }
            return row.booking?.event?.wireName ?? "invitation"
        }
    }

    /// The caller's confirmed session with Aylin: their request, her approval with the place and the meeting
    /// point as the booking holds them, then what she wrote with it, as her own ordinary message.
    @Test func aConfirmedSessionsConversationCarriesTheRequestTheApprovalAndTheInvitation() async throws {
        let world = makeWorld()
        let chat = makeChat(world)
        let session = try #require(world.storedBookings[MockCoachFixtures.callerUpcomingBookingID])
        let words = try #require(world.invitationMessage(for: session.id), "the mock world's approval came with words")

        let (all, rows) = try await thread(with: MockCoachFixtures.aylinID, in: chat)
        #expect(names(rows) == ["request", "approved", "invitation"])
        #expect(all.map(\.sentAt) == all.map(\.sentAt).sorted(), "a room's rows run forward in time")
        #expect(all.map(\.id) == all.map(\.id).sorted(), "and their ids with them")

        let (request, approved, invitation) = (rows[0], rows[1], rows[2])
        #expect(request.kind == .bookingRequested && request.senderUserId == Self.caller && request.booking?.event == nil)
        #expect(approved.kind == .bookingUpdate && approved.isSystem && approved.text == nil)
        #expect(approved.senderUserId == MockCoachFixtures.aylinID && approved.senderName == session.coachName)
        let payload = try #require(approved.booking)
        #expect(payload.bookingId == session.id && payload.offerName == session.offer.name)
        #expect(payload.minutes == session.offer.minutes && payload.startsAt == session.startsAt)
        #expect(payload.endsAt == session.endsAt)
        #expect(payload.event == .approved && payload.cancelledBy == nil && payload.place == session.venue)
        #expect(payload.meetingPoint == session.meetingPoint)
        #expect(approved.bookingSide(of: Self.caller) == .booker, "the caller reads it as the one who booked")

        #expect(invitation.kind == .text && !invitation.isSystem && invitation.text == words && invitation.booking == nil)
        #expect(invitation.senderUserId == MockCoachFixtures.aylinID)
        #expect(invitation.clientMessageId == MockChatRepository.invitationClientID(for: session.id))

        #expect(try await thread(with: MockCoachFixtures.aylinID, in: chat).rows == rows, "each row once, however often read")
    }

    /// A request withdrawn and a confirmed session called off each leave a row from the caller, who acted: a
    /// withdrawal for the request, which names no side, and a cancellation for the session, whose approval
    /// stays where it was. The rows of the caller's four bookings with Marta stand in
    /// the order they happened, whichever booking each is about.
    @Test func aCancellationIsARowFromWhoeverCancelled() async throws {
        let world = makeWorld()
        let chat = makeChat(world)
        let before = try await thread(with: MockCoachFixtures.martaID, in: chat).rows
        let earlier = ["request", "approved", "request", "approved", "notes", "request", "approved", "time_proposed"]
        // Two finished sessions and the notes on the first, the session Marta would move, then the request.
        #expect(names(before) == earlier + ["request"], "the last row is the request that waits")

        _ = try await world.cancel(id: MockCoachFixtures.callerPendingBookingID)
        _ = try await world.cancel(id: MockCoachFixtures.callerUpcomingBookingID)
        let withMarta = try await thread(with: MockCoachFixtures.martaID, in: chat).rows
        #expect(names(withMarta) == earlier + ["request", "withdrawn"], "no session was called off")
        #expect(Array(withMarta.prefix(before.count)) == before, "the rows that stood are not written again")
        let withdrawn = try #require(withMarta.last)
        #expect(withdrawn.kind == .bookingUpdate && withdrawn.senderUserId == Self.caller)
        #expect(withdrawn.booking?.bookingId == MockCoachFixtures.callerPendingBookingID)
        #expect(withdrawn.booking?.event == .withdrawn && withdrawn.booking?.cancelledBy == nil)
        #expect(withdrawn.booking?.place == nil && !withdrawn.isUnprompted)
        #expect(withdrawn.booking?.meetingPoint == nil, "only an approval says where the two meet")
        #expect(withdrawn.bookingSide(of: Self.caller) == .booker)

        let withAylin = try await thread(with: MockCoachFixtures.aylinID, in: chat)
        #expect(names(withAylin.rows) == ["request", "approved", "invitation", "cancelled"], "the approval stays")
        #expect(withAylin.rows.last?.senderUserId == Self.caller && withAylin.rows.last?.booking?.cancelledBy == .booker)
        #expect(withAylin.all.map(\.sentAt) == withAylin.all.map(\.sentAt).sorted())
    }

    /// The coach's side: an approval with words adds the confirmation and then the words, both as the caller; a
    /// decline and the coach's own cancellation are the caller's rows too.
    @Test func theCoachsAnswersAreRowsFromTheCoach() async throws {
        let world = makeWorld(callerIsCoach: true)
        let chat = makeChat(world)
        let piotr = MockCoachFixtures.personID("Piotr")
        let before = try await thread(with: piotr, in: chat).rows
        #expect(names(before) == ["request", "approved", "request", "approved", "request"], "two sessions and the request")
        #expect(before.filter { $0.kind == .bookingUpdate }.allSatisfy { $0.senderUserId == Self.caller })
        #expect(before.filter { $0.kind == .bookingRequested }.allSatisfy { $0.senderUserId == piotr })

        _ = try await world.approve(id: MockCoachFixtures.piotrRequestID, message: "  See you at the door  ")
        let after = try await thread(with: piotr, in: chat).rows
        #expect(names(after) == names(before) + ["approved", "invitation"])
        #expect(Array(after.prefix(before.count)) == before)
        let (approved, invitation) = (after[after.count - 2], after[after.count - 1])
        #expect(approved.booking?.bookingId == MockCoachFixtures.piotrRequestID && approved.senderUserId == Self.caller)
        let venue = try #require(world.storedBookings[MockCoachFixtures.piotrRequestID]?.venue)
        #expect(approved.booking?.place == venue)
        #expect(approved.bookingSide(of: Self.caller) == .coach, "the caller reads it as the coach")
        #expect(invitation.kind == .text && invitation.text == "See you at the door" && invitation.senderUserId == Self.caller)
        #expect(approved.id < invitation.id && approved.sentAt <= invitation.sentAt, "the words follow the confirmation")
        #expect(try await thread(with: piotr, in: chat).rows == after)

        _ = try await world.decline(id: MockCoachFixtures.saraRequestID)
        let withSara = try await thread(with: MockCoachFixtures.personID("Sara"), in: chat).rows
        #expect(names(withSara) == ["request", "declined"])
        #expect(withSara.last?.senderUserId == Self.caller && withSara.last?.booking?.place == nil)

        _ = try await world.cancel(id: MockCoachFixtures.miaSessionID)
        let withMia = try await thread(with: MockCoachFixtures.personID("Mia"), in: chat).rows
        #expect(names(withMia) == ["request", "approved", "cancelled"], "approved without words, then called off")
        #expect(withMia.last?.senderUserId == Self.caller && withMia.last?.booking?.cancelledBy == .coach)
    }

    /// Without a coaches world, and with someone no session was ever asked of, a conversation carries no such row.
    @Test func aConversationWithoutSessionsCarriesNoBookingRow() async throws {
        #expect(try await thread(with: MockCoachFixtures.aylinID, in: makeChat(nil)).rows.isEmpty)
        #expect(try await thread(with: MockCoachFixtures.jonasID, in: makeChat(makeWorld())).rows.isEmpty)
    }
}
