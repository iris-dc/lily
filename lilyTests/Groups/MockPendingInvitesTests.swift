import Foundation
import Testing
@testable import lily

/// The mock's pending invites: the run's own sends, listed and withdrawn by the owner and the admins with the
/// backend's refusals, and an accept that is honoured only while the invite's sender could still send it.
@MainActor
struct MockPendingInvitesTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let padel = MockGroupFixtures.padelID
    private let kickers = MockGroupFixtures.kickersID
    private let climbing = MockGroupFixtures.climbingID
    private let marta = MockGroupFixtures.memberID(for: "Marta")
    private let jonas = MockGroupFixtures.memberID(for: "Jonas")
    private let groups: MockGroupRepository
    private let invites: MockInviteRepository

    init() {
        let (identity, logger, now) = (identity, logger, now)
        groups = MockGroupRepository(identity: identity, logger: logger) { now }
        invites = MockInviteRepository(groups: groups, identity: identity, logger: logger) { now }
    }

    /// The owner of Sunday Padel Crew invites two people: both are pending, newest first, sent by the caller, and
    /// a withdrawn one leaves the list and can be invited again.
    @Test func theOwnerListsAndWithdrawsWhatWasSent() async throws {
        #expect(try await invites.pendingInvites(groupID: padel)?.isEmpty == true)
        let first = try await invites.invite(groupID: padel, userID: marta)
        let second = try await invites.invite(groupID: padel, userID: jonas)

        let pending = try #require(try await invites.pendingInvites(groupID: padel))
        #expect(pending.map(\.id) == [second.id, first.id] && pending.map(\.inviteeName) == ["Jonas", "Marta"])
        #expect(pending.allSatisfy { $0.groupId == padel && $0.inviterUserId == TestFixtures.user.id && $0.inviterName == "You" })
        #expect(pending.first?.expiresAt == second.expiresAt && pending.first?.createdAt == now)

        try await invites.withdrawInvite(groupID: padel, userID: marta)
        #expect(try await invites.pendingInvites(groupID: padel)?.map(\.inviteeUserId) == [jonas])
        #expect(try await invites.candidates(groupID: padel).first { $0.userId == marta }?.isInvited == false)
        try await invites.withdrawInvite(groupID: padel, userID: marta)
        #expect(logger.count(in: .groups, at: .info, mentioning: "withdrawn", padel, marta) == 2, "nothing pending is no failure")
        #expect(try await invites.invite(groupID: padel, userID: marta).id != first.id, "a new invite, not the old one")
    }

    /// An invite past its date is no longer pending.
    @Test func aLapsedInviteLeavesTheList() async throws {
        var clock = now
        let groups = MockGroupRepository(identity: identity, logger: logger) { clock }
        let invites = MockInviteRepository(groups: groups, identity: identity, logger: logger) { clock }
        _ = try await invites.invite(groupID: padel, userID: marta)

        clock = now + AppConfig.Inbox.mockInviteExpiry
        #expect(try await invites.pendingInvites(groupID: padel)?.isEmpty == true)
    }

    /// The backend's refusals: a member below an admin is `FORBIDDEN` (Kickers), an outsider is told what the
    /// group's reads tell them, a room has no invites to manage, and a guest is nobody.
    @Test func onlyTheOwnerAndTheAdminsManageThem() async throws {
        let room = MockEventFixtures.sunsetEventID
        let basketball = MockGroupFixtures.basketballID
        let refusals: [(String, AppError)] = [(kickers, .insufficientRole), (climbing, .groupNotFound),
                                              (basketball, .notAMember), (room, .insufficientRole)]
        for (groupID, expected) in refusals {
            await #expect(throws: expected, "\(groupID)") { try await invites.pendingInvites(groupID: groupID) }
            await #expect(throws: expected, "\(groupID)") { try await invites.withdrawInvite(groupID: groupID, userID: marta) }
        }
        let runners = try await invites.pendingInvites(groupID: MockGroupFixtures.runnersID)
        #expect(runners?.isEmpty == true, "an admin is let in")

        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await invites.pendingInvites(groupID: padel) }
        await #expect(throws: AppError.sessionExpired) { try await invites.withdrawInvite(groupID: padel, userID: marta) }
    }
}
