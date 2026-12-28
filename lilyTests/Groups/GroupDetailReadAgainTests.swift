import Foundation
import Testing
@testable import lily

/// The detail reads its own group again: on the reader's pull, and when Mine drops a group the detail still shows
/// as the caller's. A caller found out of a group they were in has its room ended on this device.
@MainActor
struct GroupDetailReadAgainTests {
    private let harness = GroupHarness()

    /// A member's detail over a loaded Mine that holds the group.
    private func makeMembersDetail(_ group: SportGroup) async -> GroupDetailViewModel {
        harness.repository.result = .success([group])
        await harness.store.reload()
        return harness.makeGroupDetailViewModel(group)
    }

    /// A seat freed up since Discover listed the group as full: the pull shows it.
    @Test func pullToRefreshReadsTheGroup() async {
        let full = SportGroup.fixture(id: "g", memberCount: 30)
        let viewModel = harness.makeGroupDetailViewModel(full)
        harness.repository.result = .success([.fixture(id: "g", memberCount: 29)])

        await viewModel.refresh()

        #expect(harness.repository.fetchedGroupIDs == ["g"] && viewModel.group.memberCount == 29)
        #expect(harness.store.groups.isEmpty && harness.rooms.endedRoomIDs.isEmpty, "a reader's group is nobody's room")
        #expect(harness.logs(.info).mentioning("Refreshed group g", "on a refresh").count == 1)
    }

    /// Removed or banned under the open detail: Mine drops the room, and the detail learns the caller's standing
    /// instead of offering a member's actions on a stale copy.
    @Test func aGroupThatLeftMineUnderTheDetailIsReadAgain() async {
        let viewModel = await makeMembersDetail(.fixture(id: "g", role: .member))
        harness.repository.result = .success([.fixture(id: "g")])

        harness.store.remove(id: "g")
        await viewModel.followStore()

        #expect(harness.repository.fetchedGroupIDs == ["g"])
        #expect(!viewModel.group.isMember && !viewModel.isGone && !viewModel.showsOpenChat)
        #expect(harness.rooms.endedRoomIDs == ["g"], "a chat under the detail closes without asking")
        #expect(harness.logs(.info).mentioning("left Mine under its detail").count == 1)
    }

    @Test func aGroupThatLeftMineAndCannotBeReadIsGone() async {
        let viewModel = await makeMembersDetail(.fixture(id: "g", visibility: .private, role: .member))
        harness.repository.result = .success([])

        harness.store.remove(id: "g")
        await viewModel.followStore()

        #expect(viewModel.isGone && harness.rooms.endedRoomIDs == ["g"])
        #expect(harness.presentedError == nil, "the screen closes; nothing was asked that could be refused")
    }

    /// Mine moving says nothing about a group it never held, and nothing while it still holds the group.
    @Test func mineMovingReadsNothingElse() async {
        let reader = harness.makeGroupDetailViewModel(.fixture(id: "public"))
        let member = await makeMembersDetail(.fixture(id: "g", role: .member))

        harness.store.add(.fixture(id: "other", role: .member))
        await reader.followStore()
        await member.followStore()

        #expect(harness.repository.fetchedGroupIDs.isEmpty && harness.rooms.endedRoomIDs.isEmpty)
    }

    @Test func aRefreshThatFailsChangesNothing() async {
        let group = SportGroup.fixture(id: "g", role: .member)
        let viewModel = await makeMembersDetail(group)
        harness.repository.thrownError = AppError.network

        await viewModel.refresh()

        #expect(viewModel.group == group && !viewModel.isGone && harness.presentedError == nil)
        #expect(harness.rooms.endedRoomIDs.isEmpty && harness.store.groups.map(\.id) == ["g"])
        #expect(harness.logs(.warning).mentioning("Could not refresh group g").count == 1)
    }

    /// Leaving or deleting through the detail a chat pushed: the room is ended here, so the chat underneath closes
    /// on its way back instead of asking for a room that is no longer the caller's.
    @Test func aLeaveAndADeleteEndTheRoomLocally() async {
        let left = await makeMembersDetail(.fixture(id: "g", role: .member))
        await left.leave()
        #expect(harness.rooms.endedRoomIDs == ["g"] && !left.isGone, "a public group's detail stays")

        let deleted = await makeMembersDetail(.fixture(id: "d", role: .owner))
        await deleted.delete()
        #expect(harness.rooms.endedRoomIDs == ["g", "d"] && deleted.isGone)
    }

    @Test func aLeaveWhoseAnswerWasLostEndsTheRoomOnceItIsSeenToHaveLanded() async {
        let viewModel = await makeMembersDetail(.fixture(id: "g", role: .member))
        harness.repository.actionError = AppError.network
        harness.repository.result = .success([.fixture(id: "g")])

        await viewModel.leave()

        #expect(harness.rooms.endedRoomIDs == ["g"] && harness.presentedError == nil)
    }

    @Test func aJoinAndARefusedLeaveEndNothing() async {
        let joined = harness.makeGroupDetailViewModel(.fixture(id: "g"))
        await joined.join()
        #expect(joined.group.isMember && harness.rooms.endedRoomIDs.isEmpty)

        let owner = await makeMembersDetail(.fixture(id: "o", role: .owner))
        harness.repository.actionError = AppError.ownerCannotLeave
        await owner.leave()
        #expect(owner.group.isMember && harness.rooms.endedRoomIDs.isEmpty)
    }
}
