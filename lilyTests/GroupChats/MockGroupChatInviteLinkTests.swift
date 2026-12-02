import Foundation
import Testing
@testable import lily

/// The mock's invite links mirror the backend's rules, over the shared group mock.
@MainActor
struct MockGroupChatInviteLinkTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let groups: MockGroupRepository
    private let chats: MockGroupChatRepository
    private let friday = MockGroupChatFixtures.fridayPadelID
    private let runners = MockGroupChatFixtures.morningRunnersID
    private let runnersToken = MockGroupChatFixtures.morningRunnersToken
    private let unknownToken = GroupChatInviteLink.fixtureToken

    init() {
        groups = MockGroupRepository(identity: identity, logger: logger)
        chats = MockGroupChatRepository(groups: groups, identity: identity, logger: logger)
    }

    private func mine() async throws -> [SportGroup] {
        try await groups.groups(in: .mine, cursor: nil, near: nil).items
    }

    private func token(of url: URL) throws -> String {
        try #require(GroupChatInviteLink(url: url)).token
    }

    private func ownChat() async throws -> SportGroup {
        let people = [MockGroupFixtures.memberID(for: "Marta"), MockGroupFixtures.memberID(for: "Jonas")]
        return try await chats.create(GroupChatDraft(name: "Sunday five", memberIDs: people))
    }

    /// The fixture chats hold fixed tokens; a chat made in the run gets one the first time a member asks, and the
    /// same one after that. Every link is one the app opens.
    @Test func aChatHasOneLinkMadeTheFirstTimeItIsAskedFor() async throws {
        let fixtureToken = try token(of: try await chats.inviteLink(chatID: friday))
        #expect(fixtureToken == MockGroupChatFixtures.fridayPadelToken)
        let own = try await ownChat()

        let first = try await chats.inviteLink(chatID: own.id)
        let again = try await chats.inviteLink(chatID: own.id)

        #expect(first == again && first.absoluteString.hasPrefix("https://api.iskra.red/join#"))
        let issued = try token(of: first)
        #expect(issued != fixtureToken && GroupChatInviteLink.isToken(issued))
    }

    @Test func theLinkIsItsMembersAlone() async throws {
        await #expect(throws: AppError.groupNotFound) { try await chats.inviteLink(chatID: runners) }
        await #expect(throws: AppError.inviteLinkUnavailable) { try await chats.inviteLink(chatID: MockGroupFixtures.kickersID) }
        await #expect(throws: AppError.groupNotFound) { try await chats.resetInviteLink(chatID: runners) }
        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await chats.inviteLink(chatID: friday) }
        await #expect(throws: AppError.sessionExpired) { try await chats.previewInvite(token: runnersToken) }
        await #expect(throws: AppError.sessionExpired) { try await chats.join(token: runnersToken) }
    }

    /// Only the owner resets; the old link is dead from that answer on, for the preview and the join alike.
    @Test func aResetIssuesANewLinkAndEndsTheOldOne() async throws {
        await #expect(throws: AppError.inviteLinkUnavailable) { try await chats.resetInviteLink(chatID: friday) }
        let own = try await ownChat()
        let old = try token(of: try await chats.inviteLink(chatID: own.id))

        let fresh = try token(of: try await chats.resetInviteLink(chatID: own.id))

        let held = try token(of: try await chats.inviteLink(chatID: own.id))
        #expect(fresh != old && GroupChatInviteLink.isToken(fresh) && held == fresh)
        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.previewInvite(token: old) }
        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.join(token: old) }
        let preview = try await chats.previewInvite(token: fresh)
        #expect(preview.chatId == own.id && preview.isMember)
    }

    /// The preview names the chat and its size, nobody in it; Mine does not list a chat the caller is not in.
    @Test func thePreviewSaysWhatTheLinkLeadsTo() async throws {
        let outside = try await chats.previewInvite(token: runnersToken)
        #expect(outside == .fixture(chatId: runners, name: "Morning runners", memberCount: 3, isMember: false))

        let inside = try await chats.previewInvite(token: MockGroupChatFixtures.fridayPadelToken)
        #expect(inside.chatId == friday && inside.isMember && inside.memberCount == 4)
        let chatsInMine = try await mine().count(where: \.isGroupChat)
        #expect(chatsInMine == 1, "a preview joins nothing")
    }

    /// A dead link is one answer for a token nobody holds and for a deleted chat's; another shape is the route's
    /// own failure, as the backend's 400 is.
    @Test func aDeadOrMalformedLinkIsRefused() async throws {
        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.previewInvite(token: unknownToken) }
        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.join(token: unknownToken) }
        await #expect(throws: AppError.inviteLinkUnavailable) { try await chats.previewInvite(token: "short") }
        await #expect(throws: AppError.inviteLinkUnavailable) { try await chats.join(token: runnersToken + "A") }

        let own = try await ownChat()
        let token = try token(of: try await chats.inviteLink(chatID: own.id))
        _ = try await groups.delete(id: own.id)
        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.previewInvite(token: token) }
        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.join(token: token) }
    }

    /// The caller becomes a member, read up to the room's latest line, with a row on the roster and the chat in
    /// Mine; a repeat answers the chat as it is.
    @Test func joiningPutsTheCallerInOnce() async throws {
        let before = try await mine().count

        let joined = try await chats.join(token: runnersToken)

        #expect(joined.id == runners && joined.role == .member && joined.memberCount == 4 && !joined.hasUnread)
        let roster = try await groups.members(id: runners)
        #expect(roster.map(\.role) == [.owner, .member, .member, .member])
        #expect(roster.contains { $0.userId == TestFixtures.user.id } && roster.first?.displayName == "Aiko")
        let after = try await mine().count
        let repeated = try await chats.join(token: runnersToken)
        let preview = try await chats.previewInvite(token: runnersToken)
        let stored = try await groups.group(id: runners)
        #expect(after == before + 1 && repeated == joined, "a repeat is no error and adds nobody")
        #expect(preview.isMember && preview.memberCount == 4 && stored.memberCount == 4)
        let line = try #require(logger.messages(in: .groups, at: .info).last)
        #expect(line.contains(runners) && line.contains(TestFixtures.user.id) && !line.contains("Morning"))
    }

    /// A chat without room refuses a newcomer in the chat's words and takes back whoever is in it.
    @Test func aFullChatRefusesANewcomer() async throws {
        let full = try await chats.previewInvite(token: MockGroupChatFixtures.cityLeagueToken)
        #expect(full.isFull && full.isClosedToCaller && full.name == "City league")
        await #expect(throws: AppError.groupChatFull) { try await chats.join(token: MockGroupChatFixtures.cityLeagueToken) }
        let chatsInMine = try await mine().count(where: \.isGroupChat)
        #expect(chatsInMine == 1)

        let padel = try await groups.group(id: friday)
        groups.store(padel.updatingMembership(padel.membership, memberCount: padel.maxMembers))
        let reopened = try await chats.join(token: MockGroupChatFixtures.fridayPadelToken)
        #expect(reopened.isMember && reopened.isFull, "a member of a full chat opens it")
    }

    /// No bans in a chat: whoever left or was removed comes back by the link until the owner resets it.
    @Test func someoneWhoLeftComesBackByTheLink() async throws {
        _ = try await groups.leave(id: friday)
        let preview = try await chats.previewInvite(token: MockGroupChatFixtures.fridayPadelToken)
        #expect(!preview.isMember && preview.memberCount == 3)

        let back = try await chats.join(token: MockGroupChatFixtures.fridayPadelToken)

        #expect(back.id == friday && back.role == .member && back.memberCount == 4)
        let rooms = try await mine()
        #expect(rooms.contains { $0.id == friday })
    }

    /// The chats behind the fixture links stay out of Mine, Discover and the people the caller may pick.
    @Test func theChatsTheCallerIsNotInStayOutOfSight() async throws {
        let discover = try await groups.groups(in: .discover(query: nil, type: nil), cursor: nil, near: nil).items
        let rooms = try await mine()
        #expect(!discover.contains { $0.isGroupChat })
        #expect(!rooms.contains { $0.id == runners || $0.id == MockGroupChatFixtures.cityLeagueID })
        await #expect(throws: AppError.groupNotFound) { try await groups.group(id: runners) }
        let candidates = try await chats.candidates(chatID: nil)
        #expect(!candidates.contains { $0.viaName == "Morning runners" || $0.viaName == "City league" })
    }
}
