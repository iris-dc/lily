import Foundation
import Testing
@testable import lily

/// The mock honours a group invite only while its sender could still send it, as the backend does: a live member
/// who is an admin or the owner, or any member while members may invite. A refused accept changes nothing.
@MainActor
struct MockInboxSenderRightTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let climbing = MockGroupFixtures.climbingID
    private let inviteID = MockInboxFixtures.inviteID
    private let noor = MockGroupFixtures.memberID(for: "Noor")
    private let groups: MockGroupRepository
    private let inbox: MockInboxRepository

    init() {
        let (identity, logger, now) = (identity, logger, now)
        groups = MockGroupRepository(identity: identity, logger: logger) { now }
        let events = MockEventRepository(now: now, identity: identity, logger: logger)
        events.rooms = groups
        let tournaments = MockTournamentRepository(groups: groups, identity: identity, logger: logger) { now }
        inbox = MockInboxRepository(groups: groups,
                                    tournaments: tournaments,
                                    events: events,
                                    identity: identity,
                                    logger: logger) { now }
    }

    private func setSender(_ role: MemberRole?) {
        groups.rosters[climbing]?.removeAll { $0.userId == noor }
        guard let role else { return }
        groups.rosters[climbing]?.append(GroupMember(userId: noor, displayName: "Noor", role: role, joinedAt: now))
    }

    private func setMembersMayInvite(_ allowed: Bool) throws {
        let index = try #require(groups.groups.firstIndex { $0.id == climbing })
        groups.groups[index] = .fixture(id: climbing, name: "Climbing Buddies", visibility: .private, membersCanInvite: allowed)
    }

    private func expectRefused(_ why: Comment) async throws {
        await #expect(throws: AppError.inviteExpired, why) { try await inbox.accept(itemID: inviteID) }
        let item = try #require(try await inbox.page(before: nil, limit: 50).items.first { $0.id == inviteID })
        #expect(item.invite?.status == .pending, "the invite stays as it was")
        #expect(groups.find(climbing)?.isMember == false, "nobody was admitted")
    }

    @Test func aSenderWhoLeftOrWasBannedInvitesNobody() async throws {
        setSender(nil)
        try await expectRefused("the sender left the group")
        setSender(.banned)
        try await expectRefused("the sender was banned")
    }

    /// A plain member's invite stands only while members may invite, and is honoured again once they may; an
    /// admin's stands either way.
    @Test func aMembersInviteFollowsTheGroupsRule() async throws {
        setSender(.member)
        try setMembersMayInvite(false)
        try await expectRefused("members' invites were closed")

        setSender(.admin)
        #expect(try await inbox.accept(itemID: inviteID).group?.isMember == true, "an admin's invite stands")
    }

    @Test func aMembersInviteIsHonouredAgainOnceMembersMayInvite() async throws {
        setSender(.member)
        try setMembersMayInvite(false)
        try await expectRefused("members' invites were closed")

        try setMembersMayInvite(true)
        let acceptance = try await inbox.accept(itemID: inviteID)
        #expect(acceptance.group?.id == climbing && acceptance.item.invite?.status == .accepted)
        #expect(try await inbox.accept(itemID: inviteID).item.invite?.status == .accepted, "a repeat answers the same")
    }

    /// The backend's page leaves out what a blocked person sent and carries it again once the block is lifted.
    @Test func aPageLeavesOutABlockedSendersInvitesWhileTheBlockStands() async throws {
        var blocked: Set<String> = [noor]
        inbox.blockedUsers = { blocked }

        let hidden = try await inbox.page(before: nil, limit: AppConfig.Inbox.pageSize)
        blocked = []
        let shown = try await inbox.page(before: nil, limit: AppConfig.Inbox.pageSize)

        let noors = [inviteID, MockInboxFixtures.eventInviteID, MockInboxFixtures.tournamentInviteID]
        #expect(hidden.items.map(\.id).allSatisfy { !noors.contains($0) }, "Noor's three invites are left out")
        let shownIDs = shown.items.map(\.id)
        #expect(hidden.items.count == shown.items.count - 3 && noors.allSatisfy { shownIDs.contains($0) })
        #expect(hidden.items.contains { $0.id == MockInboxFixtures.reminderID }, "what the app wrote stays")
    }
}
