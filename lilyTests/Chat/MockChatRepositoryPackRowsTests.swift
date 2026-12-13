import Foundation
import Testing
@testable import lily

/// The rows a mock conversation carries for the packs of sessions between its two people, as the backend posts
/// them: the request from the person who asked, then by where the pack stands the coach's approval or decline,
/// the request taken back, a close from whoever closed it; each once, placed when it happened among the rows
/// of the sessions.
@MainActor
struct MockChatRepositoryPackRowsTests {
    private static let caller = TestFixtures.user.id
    private static let marta = MockCoachFixtures.martaID
    private static let aylin = MockCoachFixtures.aylinID

    /// Every row of the conversation with `userID`, as a read leaves it.
    private func thread(with userID: String, in talk: MockConversations) async throws -> [ChatMessage] {
        let conversation = talk.groups.startDirect(with: userID, name: "Someone")
        return try await talk.chat.room(conversation.id).1
    }

    /// The rows a pack put there.
    private func packRows(_ thread: [ChatMessage]) -> [ChatMessage] {
        thread.filter { $0.pack != nil }
    }

    /// What each pack row says happened.
    private func events(_ rows: [ChatMessage]) -> [String] {
        rows.compactMap { $0.pack?.event?.wireName }
    }

    /// The caller's approved pack with Marta: their request and her approval, each with the pack as it was
    /// agreed, standing before the first session that was taken from it.
    @Test func anApprovedPacksConversationCarriesTheRequestAndTheApprovalBeforeItsSessions() async throws {
        let talk = MockConversations()
        let stored = try #require(talk.world.mock.storedPacks[MockCoachFixtures.callerActivePackID])

        let all = try await thread(with: Self.marta, in: talk)
        let rows = packRows(all)
        try #require(events(rows) == ["requested", "approved"])
        let stamps = all.map(\.sentAt)
        let ids = all.map(\.id)
        #expect(stamps == stamps.sorted() && ids == ids.sorted(), "a room's rows run forward in time, and their ids with them")
        let cards = all.filter { $0.pack != nil || $0.booking != nil }
        #expect(Array(cards.prefix(2)) == rows && cards.count > 2, "the pack was agreed before a session was asked of it")

        let (requested, approved) = (rows[0], rows[1])
        #expect(requested.kind == .packUpdate && requested.isSystem && requested.text == nil)
        #expect(requested.clientMessageId == nil && requested.booking == nil && requested.senderUserId == Self.caller)
        #expect(approved.kind == .packUpdate && approved.senderUserId == Self.marta && approved.senderName == stored.coachName)
        let payload = try #require(approved.pack)
        #expect(payload.packId == stored.id && payload.coachId == Self.marta && payload.offerName == stored.offer.name)
        #expect(payload.sessions == 5 && payload.price == stored.price && payload.event == .approved && payload.closedBy == nil)
        #expect(payload.side(of: Self.caller) == .booker, "the caller reads it as the one who asked")
        #expect(requested.pack?.event == .requested && requested.pack?.packId == stored.id)

        let again = try await thread(with: Self.marta, in: talk)
        #expect(again == all, "each row once, however often read")
    }

    /// A request that waits is one row from the person who asked, the newest of the conversation; taken back,
    /// it earns the withdrawal's row from the same person. A pack that ran and is closed earns the close's row
    /// from whoever closed it, with the side that did.
    @Test func aRequestTakenBackAndAPackClosedEachAddTheirRowOnce() async throws {
        let talk = MockConversations()
        let withAylin = try await thread(with: Self.aylin, in: talk)
        let waiting = packRows(withAylin)
        #expect(events(waiting) == ["requested"] && waiting.first?.senderUserId == Self.caller)
        #expect(withAylin.last == waiting.first, "asked after her approval of the session and her words")
        let withMarta = try await thread(with: Self.marta, in: talk)

        _ = try await talk.world.mock.cancel(coachID: Self.aylin, id: MockCoachFixtures.callerPendingPackID)
        _ = try await talk.world.mock.close(coachID: Self.marta, id: MockCoachFixtures.callerActivePackID)

        let afterAylin = try await thread(with: Self.aylin, in: talk)
        #expect(events(packRows(afterAylin)) == ["requested", "cancelled"])
        #expect(Array(afterAylin.prefix(withAylin.count)) == withAylin, "the rows that stood are not written again")
        let withdrawn = try #require(afterAylin.last)
        #expect(withdrawn.senderUserId == Self.caller && withdrawn.pack?.event == .cancelled && withdrawn.pack?.closedBy == nil)

        let afterMarta = try await thread(with: Self.marta, in: talk)
        #expect(events(packRows(afterMarta)) == ["requested", "approved", "closed"])
        #expect(Array(afterMarta.prefix(withMarta.count)) == withMarta)
        let closed = try #require(afterMarta.last)
        #expect(closed.senderUserId == Self.caller && closed.pack?.event == .closed && closed.pack?.closedBy == .booker)
        #expect(closed.pack?.side(of: Self.caller) == .booker)

        let again = try await thread(with: Self.marta, in: talk)
        #expect(again == afterMarta, "the close is told once")
    }

    /// The coach's side: a client's request is the client's row and names the caller as the pack's coach; the
    /// approval, and the close of a pack that ran, are the caller's rows.
    @Test func theCoachsAnswersAreRowsFromTheCoach() async throws {
        let talk = MockConversations(callerIsCoach: true)
        let piotr = MockCoachFixtures.personID("Piotr")
        let mia = MockCoachFixtures.personID("Mia")

        let before = try await thread(with: piotr, in: talk)
        let asked = packRows(before)
        #expect(events(asked) == ["requested"] && asked.first?.senderUserId == piotr && asked.first?.senderName == "Piotr")
        #expect(asked.first?.pack?.packId == MockCoachFixtures.piotrPackRequestID && asked.first?.pack?.coachId == Self.caller)
        #expect(asked.first?.pack?.side(of: Self.caller) == .coach, "the caller reads it as the pack's coach")

        _ = try await talk.world.mock.approve(coachID: Self.caller, id: MockCoachFixtures.piotrPackRequestID)
        let after = try await thread(with: piotr, in: talk)
        #expect(events(packRows(after)) == ["requested", "approved"] && Array(after.prefix(before.count)) == before)
        #expect(after.last?.senderUserId == Self.caller && after.last?.pack?.event == .approved)

        let withMia = try await thread(with: mia, in: talk)
        #expect(events(packRows(withMia)) == ["requested", "approved"])
        #expect(packRows(withMia).last?.senderUserId == Self.caller, "the caller approved Mia's pack")
        _ = try await talk.world.mock.close(coachID: Self.caller, id: MockCoachFixtures.miaPackID)
        let afterClose = try await thread(with: mia, in: talk)
        let closed = try #require(afterClose.last)
        #expect(closed.senderUserId == Self.caller && closed.pack?.event == .closed && closed.pack?.closedBy == .coach)
    }

    /// A decline is the coach's row; nothing follows it.
    @Test func aDeclineIsARowFromTheCoach() async throws {
        let talk = MockConversations(callerIsCoach: true)
        _ = try await talk.world.mock.decline(coachID: Self.caller, id: MockCoachFixtures.piotrPackRequestID)

        let withPiotr = try await thread(with: MockCoachFixtures.personID("Piotr"), in: talk)
        let rows = packRows(withPiotr)
        #expect(events(rows) == ["requested", "declined"] && rows.last?.senderUserId == Self.caller)
    }

    /// What a pack has earned is read off where it stands, each row at the moment the pack says it happened and
    /// under a key of its own. A pack that finished was closed by nobody and posts no close, as the backend
    /// posts none; nor does a close by a side this build cannot name, since nobody could be named as its sender.
    @Test func aPacksRowsFollowWhereItStands() throws {
        let world = MockCoachWorld()
        let now = world.clock.now
        let pending = try #require(world.mock.storedPacks[MockCoachFixtures.callerPendingPackID])
        let active = pending.approving(at: now - .hour)
        let closed = active.closing(by: .coach, at: now)

        #expect(MockPackRows(pack: pending).earned == [.requested])
        #expect(MockPackRows(pack: active).earned == [.requested, .approved])
        #expect(MockPackRows(pack: pending.declining(at: now)).earned == [.requested, .declined])
        #expect(MockPackRows(pack: pending.cancelling(at: now)).earned == [.requested, .cancelled])
        #expect(MockPackRows(pack: active.closing(by: .unknown("operator"), at: now)).earned == [.requested, .approved])
        let finished = active.finishing(at: now)
        #expect(finished.status == .closed && finished.closedBy == nil && finished.closedAt == now)
        #expect(MockPackRows(pack: finished).earned == [.requested, .approved], "closed by nobody, told to nobody")
        #expect(MockPackRows(pack: finished).postings(at: now + .day).map { $0.payload.closedBy } == [nil, nil])

        let postings = MockPackRows(pack: closed).postings(at: now + .day)
        #expect(postings.map { $0.event } == [.requested, .approved, .closed])
        #expect(postings.map { $0.by } == [.booker, .coach, .coach])
        #expect(postings.map { $0.at } == [pending.createdAt, now - .hour, now], "when each happened, never the read's moment")
        #expect(postings.map { $0.payload.closedBy } == [nil, nil, .coach])
        #expect(Set(postings.map { $0.key }).count == 3 && postings.allSatisfy { $0.key.hasPrefix("pack-\(pending.id)#") })

        let withdrawn = MockPackRows(pack: pending.cancelling(at: now)).postings(at: now + .day)
        #expect(withdrawn.map { $0.by } == [.booker, .booker] && withdrawn.last?.at == now)
    }

    /// A pack whose every session took place is closed by the backend with no side named: the conversation
    /// of its two people stays as it was and tells of no close.
    @Test func aPackThatFinishedAddsNoRowToItsConversation() async throws {
        let talk = MockConversations()
        let before = try await thread(with: Self.marta, in: talk)
        let stored = try #require(talk.world.mock.storedPacks[MockCoachFixtures.callerActivePackID])

        talk.world.mock.keep(stored.finishing(at: talk.world.clock.now))

        let after = try await thread(with: Self.marta, in: talk)
        #expect(after == before && events(packRows(after)) == ["requested", "approved"])
        #expect(talk.world.mock.storedPacks[stored.id]?.status == .closed, "the pack did end")
    }

    /// With someone no pack was ever asked of, a conversation carries no such row.
    @Test func aConversationWithoutPacksCarriesNoPackRow() async throws {
        let talk = MockConversations()
        let withJonas = try await thread(with: MockCoachFixtures.jonasID, in: talk)
        #expect(packRows(withJonas).isEmpty)
    }
}
