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

    /// Every ask is answered a link of its own, one the app opens, and each of them joins. No answer is the link
    /// a fixture chat started with, which goes on joining beside them.
    @Test func everyAskMakesALinkOfItsOwnAndEachOfThemJoins() async throws {
        let fixtureToken = MockGroupChatFixtures.fridayPadelToken
        let asked = try token(of: try await chats.inviteLink(chatID: friday))
        #expect(asked != fixtureToken && GroupChatInviteLink.isToken(asked))
        let own = try await ownChat()

        let first = try await chats.inviteLink(chatID: own.id)
        let again = try await chats.inviteLink(chatID: own.id)

        #expect(first != again && first.absoluteString.hasPrefix("https://iskra.red/join#"))
        for token in [try token(of: first), try token(of: again)] {
            #expect(try await chats.previewInvite(token: token).chatId == own.id)
        }
        for token in [asked, fixtureToken] {
            #expect(try await chats.join(token: token).id == friday)
        }
        #expect(!logger.entries.contains { $0.message.contains(asked) || $0.message.contains(fixtureToken) })
    }

    /// A chat holds as many live links as the backend lets it. One more ends the asker's own oldest, so nobody
    /// ends another member's links by asking; the fixture's link, its owner's, joins all along.
    @Test func oneLinkMoreThanAChatHoldsEndsTheAskersOwnOldest() async throws {
        let cap = AppConfig.InviteLinks.maxLivePerChat
        var mine: [String] = []
        for _ in 0..<(cap - 1) { mine.append(try token(of: try await chats.inviteLink(chatID: friday))) }
        #expect(Set(mine).count == cap - 1 && chats.inviteLinks[friday]?.count == cap)

        let oneMore = try token(of: try await chats.inviteLink(chatID: friday))

        #expect(chats.inviteLinks[friday]?.count == cap)
        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.previewInvite(token: mine[0]) }
        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.join(token: mine[0]) }
        for token in mine.dropFirst() + [oneMore, MockGroupChatFixtures.fridayPadelToken] {
            #expect(try await chats.previewInvite(token: token).chatId == friday)
        }
    }

    /// An asker who holds none of a chat's links ends the chat's oldest; with one of their own among them, the
    /// next ask over the cap ends that one and leaves everybody else's.
    @Test func anAskerWhoHoldsNoneEndsTheChatsOldest() async throws {
        let cap = AppConfig.InviteLinks.maxLivePerChat
        let noor = MockGroupFixtures.memberID(for: "Noor")
        let others = (1..<cap).map { MockInviteLink(token: "MockNoorsInviteLink\(100 + $0)", askedBy: noor) }
        chats.inviteLinks[friday]?.append(contentsOf: others)

        let first = try token(of: try await chats.inviteLink(chatID: friday))

        let oldest = MockGroupChatFixtures.fridayPadelToken
        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.previewInvite(token: oldest) }
        #expect(chats.inviteLinks[friday]?.map(\.token) == others.map(\.token) + [first])

        let second = try token(of: try await chats.inviteLink(chatID: friday))

        await #expect(throws: AppError.inviteLinkNotFound) { try await chats.previewInvite(token: first) }
        #expect(chats.inviteLinks[friday]?.map(\.token) == others.map(\.token) + [second])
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

    /// A list over the cap gives up the asker's own first, oldest first, and the chat's oldest only for what
    /// those do not cover: the backend's rule for a list a lowered cap left too long.
    @Test func aListOverTheCapGivesUpTheAskersOwnFirst() async throws {
        let cap = AppConfig.InviteLinks.maxLivePerChat
        let noor = MockGroupFixtures.memberID(for: "Noor")
        var listed = (0..<(cap + 2)).map { MockInviteLink(token: "MockNoorsInviteLink\(100 + $0)", askedBy: noor) }
        listed[7] = MockInviteLink(token: "MockCallersInviteLink7", askedBy: TestFixtures.user.id)
        listed[cap + 1] = MockInviteLink(token: "MockCallersInviteLink9", askedBy: TestFixtures.user.id)
        chats.inviteLinks[friday] = listed

        let asked = try token(of: try await chats.inviteLink(chatID: friday))

        let kept = listed.enumerated().filter { ![0, 7, cap + 1].contains($0.offset) }.map(\.element.token)
        #expect(chats.inviteLinks[friday]?.map(\.token) == kept + [asked] && kept.count == cap - 1)
    }

    /// Only the owner resets; every link of the chat, whoever asked for it, is dead from that answer on, for
    /// the preview and the join alike, and the answer is the only one that joins until somebody asks again.
    @Test func aResetEndsEveryLinkAndAnswersTheOnlyOneThatJoins() async throws {
        await #expect(throws: AppError.inviteLinkUnavailable) { try await chats.resetInviteLink(chatID: friday) }
        let own = try await ownChat()
        let martas = MockInviteLink(token: "MockMartasInviteLink01", askedBy: MockGroupFixtures.memberID(for: "Marta"))
        chats.inviteLinks[own.id, default: []].append(martas)
        #expect(try await chats.previewInvite(token: martas.token).chatId == own.id, "a member's link joins")
        let old = [try token(of: try await chats.inviteLink(chatID: own.id)),
                   try token(of: try await chats.inviteLink(chatID: own.id)),
                   martas.token]

        let fresh = try token(of: try await chats.resetInviteLink(chatID: own.id))

        #expect(!old.contains(fresh) && GroupChatInviteLink.isToken(fresh) && chats.inviteLinks[own.id]?.count == 1)
        for token in old {
            await #expect(throws: AppError.inviteLinkNotFound) { try await chats.previewInvite(token: token) }
            await #expect(throws: AppError.inviteLinkNotFound) { try await chats.join(token: token) }
        }
        let preview = try await chats.previewInvite(token: fresh)
        #expect(preview.chatId == own.id && preview.isMember)
        let asked = try token(of: try await chats.inviteLink(chatID: own.id))
        #expect(asked != fresh && chats.inviteLinks[own.id]?.map(\.token) == [fresh, asked], "an ask after it is one more")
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
