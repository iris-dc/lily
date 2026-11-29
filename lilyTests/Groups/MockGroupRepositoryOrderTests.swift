import Foundation
import Testing
@testable import lily

/// Mine's and Discover's orders against the backend's contract; a sibling file because the main suite is near the type-body limit.
extension MockGroupRepositoryTests {
    /// A group created now is silent and the newest activity, so it leads Mine; every row with a message precedes the
    /// silent rows (the two joined event rooms without a line yet, then the Kickers Cup room), ordered by creation.
    @Test func theMockOrdersMineLikeTheBackend() async throws {
        let repository = makeRepository()
        let created = try await repository.create(.fixture())

        let mine = try await repository.groups(in: .mine, cursor: nil, near: nil).items

        #expect(mine.first?.id == created.id, "a group just created leads Mine, as it will after the reload")
        #expect(mine.map(\.id) == mine.sorted(by: SportGroup.mineOrder).map(\.id))
        let silent = mine.filter { $0.lastMessageAt == nil }
        #expect(silent.map(\.name) == [created.name, "Tempelhof Sevens", "Easy 8k loop", "Sunrise yoga", "Kickers Cup"])
        let lastWithMessage = try #require(mine.firstIndex { $0.name == "Sunday Padel Crew" })
        let silentFixture = try #require(mine.firstIndex { $0.name == "Kickers Cup" })
        #expect(lastWithMessage < silentFixture, "the silent fixture follows every row with a message")
    }

    /// A line posted in a room moves the room's last message, as the backend's bookkeeping does, so a reload keeps it
    /// where the Chats list put it; an older line changes nothing.
    @Test func aPostedLineMovesTheRoomsLastMessage() async throws {
        let repository = makeRepository()
        let line = ChatMessage.fixture(id: "z1", groupID: MockGroupFixtures.padelID, sentAt: .now + 60)

        repository.noteMessage(line, in: MockGroupFixtures.padelID)
        repository.noteMessage(.fixture(id: "a1", groupID: MockGroupFixtures.padelID, sentAt: .distantPast),
                               in: MockGroupFixtures.padelID)

        let mine = try await repository.groups(in: .mine, cursor: nil, near: nil).items
        #expect(mine.first?.id == MockGroupFixtures.padelID)
        #expect(mine.first?.lastMessageId == "z1")
    }

    /// The backend reads a blank query as none and trims the rest: the mock browses on a blank one and the remote sends
    /// the position without `q`; a typed one goes out trimmed and without the position.
    @Test func aBlankQueryIsABrowseOnBothSides() async throws {
        let center = AppConfig.Location.mockCenter
        let repository = makeRepository()
        let browse = try await repository.groups(in: .discover(query: nil, type: nil), cursor: nil, near: center).items
        #expect(browse.map(\.name) == ["Spree Volley", "Berlin Basketball", "Kreuzberg Kickers", "Tempelhof Runners"])
        for blank in ["", "   "] {
            let page = try await repository.groups(in: .discover(query: blank, type: nil), cursor: nil, near: center)
            #expect(page.items.map(\.id) == browse.map(\.id), "a blank query is a browse")
        }
        let searched = try await repository.groups(in: .discover(query: "ber", type: nil), cursor: nil, near: center)
        #expect(searched.items.map(\.name) == ["Berlin Basketball"])

        let client = FakeAPIClient()
        client.responses = [Page<SportGroup>(items: []), Page<SportGroup>(items: [])]
        let remote = RemoteGroupRepository(client: client, identity: identity)
        _ = try await remote.groups(in: .discover(query: "  ", type: nil), cursor: nil, near: center)
        _ = try await remote.groups(in: .discover(query: " ber ", type: nil), cursor: nil, near: center)
        #expect(client.requests[0].queryItems.map(\.name) == ["scope", "limit", "lat", "lon"])
        #expect(client.requests[1].queryItems.map(\.name) == ["scope", "q", "limit"])
        #expect(client.requests[1].queryItems.first { $0.name == "q" }?.value == "ber")
    }
}
