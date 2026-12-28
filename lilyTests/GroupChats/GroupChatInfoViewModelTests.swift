import Foundation
import Testing
@testable import lily

@MainActor
struct GroupChatInfoViewModelTests {
    private let harness = GroupHarness()
    /// The detail ends the room and this screen asks whether it was ended: one record for both.
    private var rooms: SpyRoomEnding { harness.rooms }

    private func makeViewModel(_ chat: SportGroup, context: GroupDetailContext = .fromChat) async -> GroupChatInfoViewModel {
        harness.repository.result = .success([chat])
        await harness.store.reload()
        return GroupChatInfoViewModel(detail: harness.makeGroupDetailViewModel(chat, context: context), rooms: rooms)
    }

    @Test func theOwnerRenamesAndDeletesAndAMemberLeavesAndReports() async {
        let owner = await makeViewModel(.groupChatFixture(role: .owner))
        #expect(owner.canAddPeople && owner.canRename && owner.canDelete && !owner.canLeave && !owner.canReport)
        #expect(owner.showsMenu)

        let member = await makeViewModel(.groupChatFixture(role: .member))
        #expect(member.canAddPeople && !member.canRename && !member.canDelete && member.canLeave && member.canReport)
        #expect(member.showsMenu)
    }

    @Test func aFullChatTakesNobodyMore() async {
        let full = await makeViewModel(.groupChatFixture(memberCount: 50, role: .owner))
        #expect(!full.canAddPeople)
    }

    /// Reached from the chat there is no way back into it; opened on its own the chat is one tap away.
    @Test func openChatShowsOnlyOutsideTheChat() async {
        #expect(!(await makeViewModel(.groupChatFixture())).detail.showsOpenChat)
        #expect(await makeViewModel(.groupChatFixture(), context: .standalone).detail.showsOpenChat)
    }

    @Test func leavingEndsTheRoomEverywhereAndClosesTheScreen() async {
        let viewModel = await makeViewModel(.groupChatFixture(id: "c", role: .member))

        await viewModel.leave()

        #expect(viewModel.hasEnded && rooms.endedRoomIDs == ["c"])
        #expect(harness.store.groups.isEmpty && !viewModel.access.isMember && harness.presentedError == nil)
    }

    @Test func deletingEndsTheRoomEverywhere() async {
        let viewModel = await makeViewModel(.groupChatFixture(id: "c", role: .owner))

        await viewModel.delete()

        #expect(viewModel.hasEnded && rooms.endedRoomIDs == ["c"] && viewModel.detail.isGone)
        #expect(harness.store.groups.isEmpty)
    }

    @Test func aRefusedLeaveKeepsTheRoomAndTheScreen() async {
        let viewModel = await makeViewModel(.groupChatFixture(id: "c", role: .member))
        harness.repository.actionError = AppError.rateLimited(retryAfter: nil)

        await viewModel.leave()

        #expect(!viewModel.hasEnded && rooms.endedRoomIDs.isEmpty && harness.store.groups.count == 1)
        #expect(harness.presentedError == .rateLimited(retryAfter: nil))
    }

    /// A leave whose answer was lost but landed (the refetch finds the caller out) ends the room all the same.
    @Test func aLostAnswerThatLandedStillEndsTheRoom() async {
        let viewModel = await makeViewModel(.groupChatFixture(id: "c", role: .member))
        harness.repository.actionError = AppError.network
        harness.repository.result = .success([])

        await viewModel.leave()

        #expect(viewModel.hasEnded && rooms.endedRoomIDs == ["c"] && harness.presentedError == nil)
    }

    /// A second leave after the first settled ends nothing twice.
    @Test func theRoomIsEndedOnce() async {
        let viewModel = await makeViewModel(.groupChatFixture(id: "c", role: .member))

        await viewModel.leave()
        await viewModel.leave()

        #expect(rooms.endedRoomIDs == ["c"])
    }

    /// A leave whose answer came for a caller who signed out meanwhile settled nothing: the chat on screen still
    /// carries the membership it had.
    @Test func anAnswerForAPreviousCallerEndsNothing() async {
        let viewModel = await makeViewModel(.groupChatFixture(id: "c", role: .member))
        let identity = harness.identity
        harness.repository.onLeave = { identity.currentUserID = "u-someone-else" }

        await viewModel.leave()

        #expect(!viewModel.hasEnded && rooms.endedRoomIDs.isEmpty && viewModel.chat.isMember)
    }

    /// A removal still out when the delete landed answers late: the chat that ended does not come back to Mine.
    @Test func anAnswerAfterTheChatEndedIsIgnored() async {
        let viewModel = await makeViewModel(.groupChatFixture(id: "c", role: .owner))
        await viewModel.delete()
        #expect(viewModel.hasEnded && harness.store.groups.isEmpty)

        viewModel.accept(.groupChatFixture(id: "c", memberCount: 3, role: .owner))

        #expect(harness.store.groups.isEmpty)
    }

    /// The caller left from an info screen pushed over this one (through the chat it opened): Mine moves, and this
    /// screen closes too.
    @Test func aChatEndedFromAnotherScreenClosesThisOneOnTheNextRefresh() async {
        let viewModel = await makeViewModel(.groupChatFixture(id: "c", role: .member), context: .standalone)
        await viewModel.followStore()
        #expect(!viewModel.hasEnded)

        rooms.endRoomLocally("c", reason: "left elsewhere")
        await viewModel.followStore()

        #expect(viewModel.hasEnded)
    }

    @Test func aSheetsChangeReachesTheChatAndMine() async {
        let viewModel = await makeViewModel(.groupChatFixture(id: "c", memberCount: 4, role: .owner))
        let grown = SportGroup.groupChatFixture(id: "c", name: "Saturday padel", memberCount: 6, role: .owner)

        viewModel.accept(grown)

        #expect(viewModel.chat == grown && harness.store.groups == [grown] && !viewModel.hasEnded)
        #expect(rooms.endedRoomIDs.isEmpty)
    }
}
