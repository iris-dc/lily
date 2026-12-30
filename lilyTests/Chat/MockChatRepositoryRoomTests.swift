import Foundation
import Testing
@testable import lily

/// The mock's per-room rules: sent lines' order, the clear's floor and marker, deletes, a client id per sender.
extension MockChatRepositoryTests {
    /// Every room the caller is in. `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let joinedRoomIDs: [String] = MockGroupFixtures.make(now: .now).filter(\.isMember).map(\.id)

    @Test(arguments: joinedRoomIDs)
    func aSentMessageSortsAfterEveryFixtureRowInEveryRoom(room: String) async throws {
        let repository = makeRepository()
        let fixtures = try await repository.newest(groupID: room).items

        let sent = try await repository.send(groupID: room, draft("hi", clientID: "c-1"))

        let page = try await repository.newest(groupID: room).items
        #expect(page.map(\.id) == page.map(\.id).sorted())
        #expect(page.last == sent.message)
        #expect(page.count == fixtures.count + 1)
        let before = try await repository.older(groupID: room, before: sent.message.id).items
        #expect(before == fixtures)
        // A silent event room ships no fixture rows, so there is no cursor to page after: the sent line is the page.
        if let newestFixtureID = fixtures.last?.id {
            let after = try await repository.newer(groupID: room, after: newestFixtureID).items
            #expect(after == [sent.message])
        }
    }

    @Test(arguments: joinedRoomIDs)
    func consecutiveSendsKeepTheirOrder(room: String) async throws {
        let repository = makeRepository()

        let first = try await repository.send(groupID: room, draft("one", clientID: "c-1"))
        let second = try await repository.send(groupID: room, draft("two", clientID: "c-2"))
        let page = try await repository.newest(groupID: room).items
        #expect(page.map(\.id) == page.map(\.id).sorted())
        #expect(page.suffix(2).map(\.text) == ["one", "two"])
        #expect(second.message.id > first.message.id)

        let cleared = try await repository.clearHistory(groupID: room)
        let visible = try await repository.newest(groupID: room).items
        let newestFixture = MockChatFixtures.newestMessageID(for: room)
        let belowNewestFixture = try await repository.older(groupID: room, before: newestFixture).items
        let readMarker = MockChatFixtures.lastReadMessageID(for: room)
        let aboveReadMarker = try await repository.newer(groupID: room, after: readMarker).items
        #expect(visible.isEmpty && belowNewestFixture.isEmpty && aboveReadMarker.isEmpty)

        let third = try await repository.send(groupID: room, draft("three", clientID: "c-3"))
        let afterClear = try await repository.newest(groupID: room).items
        let aboveFloor = try await repository.newer(groupID: room, after: cleared.historyFloor).items
        let belowThird = try await repository.older(groupID: room, before: third.message.id).items
        #expect(afterClear.map(\.text) == ["three"] && aboveFloor.map(\.text) == ["three"])
        #expect(belowThird.isEmpty, "the floor hides the fixtures and the two earlier sends")
    }

    /// A clear parks the caller's marker at the floor, above every row the room held, so the room reads as read and a
    /// later mark below the floor never reopens it.
    @Test(arguments: [MockGroupFixtures.kickersID, MockGroupFixtures.martaConversationID])
    func clearingReadsTheRoomAsRead(room: String) async throws {
        let repository = makeRepository()
        let fixtureMarker = MockChatFixtures.lastReadMessageID(for: room)
        let untouched = try await groups.group(id: room)
        #expect(untouched.hasUnread, "the fixture room starts unread")
        _ = try await repository.markRead(groupID: room, messageID: fixtureMarker)
        let marked = try await groups.group(id: room)
        #expect(marked.hasUnread, "the marker alone is not what reads the room")

        let cleared = try await repository.clearHistory(groupID: room)

        let group = try await groups.group(id: room)
        #expect(!group.hasUnread)
        #expect(group.membership?.lastReadMessageId == cleared.historyFloor)
        let mine = try await groups.groups(in: .mine, cursor: nil, near: nil).items
        #expect(!mine.contains { $0.id == room && $0.hasUnread }, "nothing in Mine counts the room towards the badge")
        let belowFloor = MockChatFixtures.newestMessageID(for: room)
        let marker = try await repository.markRead(groupID: room, messageID: belowFloor)
        #expect(marker.lastReadMessageId == cleared.historyFloor, "a mark below the floor never reopens the room")
    }

    @Test func deleteIsIdempotentAndAdminsMayDelete() async throws {
        let repository = makeRepository()
        try await deletingTwiceTombstonesOnceAndPublishesOnce(in: repository)
        try await anAdminDeletesAnotherSendersLine(in: repository)
    }

    private func deletingTwiceTombstonesOnceAndPublishesOnce(in repository: MockChatRepository) async throws {
        let page = try await repository.newest(groupID: kickers).items
        let own = try #require(page.first { $0.senderUserId == "mock-apple" })
        var received: [RealtimeEnvelope] = []
        let stream = transport.subscribe(to: .room(groupID: kickers, epoch: 1))
        let reader = Task {
            for try await delivery in stream {
                if case .envelope(let envelope) = delivery { received.append(envelope) }
            }
        }

        let first = try await repository.delete(groupID: kickers, messageID: own.id)
        let second = try await repository.delete(groupID: kickers, messageID: own.id)

        #expect(first.isDeleted)
        #expect(second == first)
        await settle(until: { sleep.held == [AppConfig.Chat.mockEchoDelay] })
        sleep.release()
        await settle(until: { received == [.messageDeleted(groupID: kickers, id: own.id)] })
        reader.cancel()
        #expect(sleep.requested == [AppConfig.Chat.mockEchoDelay], "the replay publishes nothing")
        let after = try await repository.newest(groupID: kickers).items
        #expect(after.first { $0.id == own.id }?.isDeleted == true)
        #expect(after.count == page.count, "a tombstone stays a row")
    }

    /// In Runners, where the caller is an admin, so no identity switch is needed.
    private func anAdminDeletesAnotherSendersLine(in repository: MockChatRepository) async throws {
        let runners = MockGroupFixtures.runnersID
        let page = try await repository.newest(groupID: runners).items
        let others = try #require(page.first { $0.senderUserId != "mock-apple" && !$0.isSystem })

        let deleted = try await repository.delete(groupID: runners, messageID: others.id)

        #expect(deleted.isDeleted && deleted.id == others.id)
        let after = try await repository.newest(groupID: runners).items
        #expect(after.first { $0.id == others.id }?.isDeleted == true)
    }

    /// Like the backend, a client id is deduplicated per sender: under an id another member used the caller
    /// gets a row of their own, and each sender's repeat replays that sender's message.
    @Test func aClientIDAnotherSenderUsedStoresTheCallersOwnRow() async throws {
        let repository = makeRepository()
        let mine = try await repository.send(groupID: kickers, draft("mine", clientID: "c-9")).message
        let count = try await repository.newest(groupID: kickers).items.count
        let marta = MockGroupFixtures.memberID(for: "Marta")
        identity.currentUserID = marta

        let hers = try await repository.send(groupID: kickers, draft("hers", clientID: "c-9")).message
        let hersAgain = try await repository.send(groupID: kickers, draft("hers", clientID: "c-9")).message

        let page = try await repository.newest(groupID: kickers).items
        #expect(page.count == count + 1 && hers.id != mine.id && hersAgain.id == hers.id)
        #expect(hers.senderUserId == marta && hers.text == "hers" && hers.clientMessageId == "c-9" && page.last?.id == hers.id)
        #expect(page.filter { $0.clientMessageId == "c-9" }.map(\.senderUserId) == ["mock-apple", marta])
        identity.currentUserID = "mock-apple"
        let mineAgain = try await repository.send(groupID: kickers, draft("mine", clientID: "c-9")).message
        #expect(mineAgain.id == mine.id && mineAgain.text == "mine", "the first sender's repeat is still theirs")
        #expect(try await repository.newest(groupID: kickers).items.count == count + 1)
    }

    /// The empty-room rule is keyed on the room's kind, not an id prefix: a game created in the run (a UUID id)
    /// opens on no fixture rows, only what its players write.
    @Test func aFreshlyCreatedEventsRoomStartsEmpty() async throws {
        let repository = makeRepository()
        let events = MockEventRepository(identity: identity, logger: logger)
        events.rooms = groups
        var draft = EventDraft(startsAt: Date(timeIntervalSince1970: 1_800_000_000).addingTimeInterval(7_200))
        draft.fillRequired()
        let created = try await events.create(draft)

        let page = try await repository.newest(groupID: created.id)

        #expect(page.items.isEmpty && !page.hasMore)
    }

    /// Like the backend: a send into a room that held nothing unread for its sender moves their marker onto the
    /// message and says so, in a new conversation and in a room they had read; a room with a line they have not
    /// read keeps its marker and its flag, and a repeat moves nothing.
    @Test func aSendMovesItsSendersMarkerOnlyWhereNothingWasUnread() async throws {
        let repository = makeRepository()
        let started = groups.startDirect(with: "mock-user-new", name: "Nina")
        let fixtures = MockGroupFixtures.make(now: .now)
        let read = try #require(fixtures.first { $0.isMember && !$0.hasUnread && $0.lastMessageId != nil })
        let unread = try #require(fixtures.first { $0.isMember && $0.hasUnread })
        #expect(!started.hasUnread)

        for room in [started.id, read.id] {
            let sent = try await repository.send(groupID: room, draft("hi", clientID: "c-1"))
            #expect(sent.lastReadMessageId == sent.message.id && sent.movedReadMarker)
            #expect(try await groups.group(id: room).hasUnread == false, "their own line is no news to them")
        }

        let sent = try await repository.send(groupID: unread.id, draft("hi", clientID: "c-1"))
        #expect(sent.lastReadMessageId == nil && !sent.movedReadMarker)
        #expect(try await groups.group(id: unread.id).hasUnread, "a line they have not read keeps the room unread")
        let replay = try await repository.send(groupID: read.id, draft("hi", clientID: "c-1"))
        #expect(replay.lastReadMessageId == nil, "a repeat answers the stored message and moves nothing")
    }

    private func draft(_ text: String, clientID: String) -> MessageDraft {
        var message = MessageDraft(clientMessageID: clientID)
        message.text = text
        return message
    }
}
