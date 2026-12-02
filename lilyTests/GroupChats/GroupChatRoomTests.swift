import Foundation
import Testing
@testable import lily

/// A group chat as a room among the others: on Chats and never among the communities, its roster with removals
/// alone, and ended everywhere the moment the caller is out of it.
@MainActor
struct GroupChatRoomTests {
    @Test func communitiesLeaveGroupChatsOut() async {
        let harness = GroupHarness()
        harness.repository.result = .success([.fixture(id: "g", role: .member), .groupChatFixture(id: "c", role: .owner)])

        await harness.store.reload()

        #expect(harness.store.groups.map(\.id) == ["g", "c"] && harness.store.communities.map(\.id) == ["g"])
        #expect(harness.store.eligibleForEvents.map(\.id) == ["g"], "a chat hosts nothing")
    }

    /// The owner removes a member and nothing else; a chat keeps no bans, so none are asked for.
    @Test func theOwnersRosterOffersRemovalsAloneAndLoadsNoBans() async {
        let harness = GroupHarness()
        let ines = GroupMember.fixture(userId: "u-2", role: .member)
        harness.repository.members = [ines]
        let viewModel = harness.makeMembersViewModel(group: .groupChatFixture(id: "c", role: .owner))

        await viewModel.load()

        #expect(viewModel.actions(for: ines) == [.remove] && !viewModel.showsBans)
        #expect(harness.repository.rosterRequests == ["c"] && harness.repository.bansRequests.isEmpty)

        await viewModel.perform(.remove, on: ines)
        #expect(harness.repository.removals.map(\.userID) == ["u-2"] && harness.changed.first?.memberCount == 3)
    }

    @Test func aMembersRosterOffersNothing() {
        let harness = GroupHarness()
        let viewModel = harness.makeMembersViewModel(group: .groupChatFixture(role: .member))

        #expect(viewModel.actions(for: .fixture(userId: "u-2", role: .member)).isEmpty)
        #expect(viewModel.actions(for: .fixture(userId: "u-3", role: .owner)).isEmpty && !viewModel.showsBans)
    }

    /// The banned list is for whoever may ban, which a group's admin may.
    @Test func aGroupsAdminLoadsTheBans() async {
        let harness = GroupHarness()
        let viewModel = harness.makeMembersViewModel(group: .fixture(id: "g", role: .admin))

        await viewModel.load()

        #expect(viewModel.showsBans && harness.repository.bansRequests == ["g"])
    }

    /// Left or deleted on this device while the chat is listening (the split view's detail): it closes and the room
    /// leaves Mine, the cache and the subscriptions at once, with no connection to echo it.
    @Test func endingARoomLocallyClosesItsOpenChatAndDropsItEverywhere() async {
        let (harness, viewModel) = await openChat()
        #expect(harness.store.groups.map(\.id) == ["c"] && !viewModel.isGone)

        harness.controller.endRoomLocally("c", reason: "left or deleted on this device")
        await settle(until: { viewModel.isGone })

        #expect(harness.store.groups.isEmpty && harness.cache.room(for: "c") == nil)
        #expect(harness.controller.openRoom == nil && harness.controller.subscribedRooms["c"] == nil)
        #expect(harness.chatLogs(.info).contains { $0.contains("Group c dropped") })
    }

    /// The chat was covered by its info screen (its live task cancelled) when the caller left: on the way back it
    /// closes at once, asking the backend nothing and showing no popup about a group that is not found.
    @Test func aCoveredChatWhoseRoomWasEndedClosesOnTheWayBackWithoutARequest() async {
        let (harness, viewModel) = await openChat()
        await viewModel.cancel()
        let requests = harness.chat.newestGroupIDs.count + harness.chat.newerRequests.count

        harness.controller.endRoomLocally("c", reason: "left or deleted on this device")
        await viewModel.appear()

        #expect(viewModel.isGone && harness.errorCenter.current == nil)
        #expect(harness.chat.newestGroupIDs.count + harness.chat.newerRequests.count == requests)
        #expect(harness.controller.openRoom == nil && harness.cache.room(for: "c") == nil)
    }

    /// A room the caller was put back in is theirs again: Mine lists it, so nothing recorded before closes its chat.
    @Test func aRoomMineListsAgainIsNoLongerEnded() async {
        let (harness, viewModel) = await openChat()
        await viewModel.cancel()
        harness.controller.endRoomLocally("c", reason: "left or deleted on this device")
        #expect(harness.controller.hasEndedLocally("c"))

        await harness.store.reload()
        harness.controller.syncRooms()

        #expect(!harness.controller.hasEndedLocally("c"))
        await viewModel.appear()
        #expect(!viewModel.isGone)
    }

    /// Once a settled Mine lists the room again the record is gone, so a later drop of it (the owner removed the
    /// caller) is not this device's ending.
    @Test func aSettledMineClearsTheRecord() async {
        let (harness, viewModel) = await openChat()
        await viewModel.cancel()
        harness.controller.endRoomLocally("c", reason: "left or deleted on this device")
        await harness.store.reload()
        harness.controller.syncRooms()

        harness.controller.removeGroupLocally("c", reason: "removed by the owner")

        #expect(!harness.controller.hasEndedLocally("c"))
    }

    /// Another caller on this device starts with nothing recorded.
    @Test func signingOutForgetsTheEndedRooms() async {
        let (harness, viewModel) = await openChat()
        await viewModel.cancel()
        harness.controller.endRoomLocally("c", reason: "left or deleted on this device")
        #expect(harness.controller.hasEndedLocally("c"))

        harness.controller.sessionDidEnd()

        #expect(!harness.controller.hasEndedLocally("c"))
    }

    /// The leave answered while the chat, back on screen, was still loading its page: nobody was listening, so the
    /// chat asks once more when the page is in and closes without a popup, whatever the page answered.
    @Test func aRoomEndedWhileThePageLoadsClosesTheChatWithoutAPopup() async {
        let (harness, viewModel) = await openChat()
        await viewModel.cancel()
        let requests = harness.chat.newestGroupIDs.count + harness.chat.newerRequests.count
        harness.chat.holdsRequests = true

        let appear = Task { await viewModel.appear() }
        await settle(until: { harness.chat.newestGroupIDs.count + harness.chat.newerRequests.count > requests })
        harness.controller.endRoomLocally("c", reason: "left or deleted on this device")
        harness.chat.pageError = AppError.groupNotFound
        harness.chat.releaseRequests()
        await appear.value

        #expect(viewModel.isGone && harness.errorCenter.current == nil)
    }

    /// Mine moved while the chat was on screen and a live join then made the chat's count the newer one: the way
    /// back keeps it.
    @Test func aLiveCountOutlivesAnOlderMine() async {
        let (harness, viewModel) = await openChat()
        harness.store.add(.groupChatFixture(id: "c", memberCount: 5, role: .member))
        let room = RealtimeChannel.room(groupID: "c", epoch: 1)
        harness.transport.post(.memberJoined(groupID: "c", member: .fixture(), memberCount: 6, channelEpoch: 1), to: room)
        await settle(until: { viewModel.group.memberCount == 6 })
        await viewModel.cancel()

        await viewModel.appear()

        #expect(viewModel.group.memberCount == 6)
    }

    /// The info screen renamed the chat and added people while it covered the chat: back on screen, the chat takes
    /// Mine's copy, so its title and count follow without a live echo.
    @Test func aCoveredChatAdoptsWhatItsInfoScreenChanged() async {
        let (harness, viewModel) = await openChat()
        await viewModel.cancel()

        harness.store.add(.groupChatFixture(id: "c", name: "Saturday padel", memberCount: 6, role: .member))
        await viewModel.appear()

        #expect(viewModel.group.name == "Saturday padel" && viewModel.group.memberCount == 6)
        #expect(viewModel.subtitle == AppBranding.Groups.members(6))
    }

    /// Mine's copy moved only with a message: the chat's own copy, which heard a join live, is the fresher one.
    @Test func aCoveredChatKeepsItsOwnCountWhenMineOnlyMovedWithAMessage() async {
        let (harness, viewModel) = await openChat()
        let room = RealtimeChannel.room(groupID: "c", epoch: 1)
        harness.transport.post(.memberJoined(groupID: "c", member: .fixture(), memberCount: 5, channelEpoch: 1), to: room)
        await settle(until: { viewModel.group.memberCount == 5 })
        await viewModel.cancel()

        harness.store.noteMessage(.fixture(id: "m9", groupID: "c"), in: "c")
        await viewModel.appear()

        #expect(viewModel.group.memberCount == 5)
    }

    /// A chat just made opens on its empty state: its room is cached as loaded and holding nothing; a room already
    /// held is left as it is.
    @Test func aNewChatsRoomStartsEmptyAndLoaded() {
        let harness = RealtimeHarness()
        harness.cache.startEmpty(groupID: "c", channelEpoch: 1)
        let room = harness.cache.room(for: "c")
        #expect(room?.hasHistory == true && room?.messages.isEmpty == true && room?.channelEpoch == 1)

        harness.cache.update(groupID: "c") { $0.insert(.fixture(id: "m1", groupID: "c")) }
        harness.cache.startEmpty(groupID: "c", channelEpoch: 1)
        #expect(harness.cache.room(for: "c")?.messages.count == 1)
    }

    @Test func endingARoomNobodyHasOpenOnlyDropsIt() async {
        let harness = RealtimeHarness()
        harness.groups.result = .success([.groupChatFixture(id: "c", role: .member), .fixture(id: "g", role: .member)])
        await harness.store.reload()

        harness.controller.endRoomLocally("c", reason: "left or deleted on this device")

        #expect(harness.store.groups.map(\.id) == ["g"])
    }

    /// A chat on screen over a cached room, with Mine listing it.
    private func openChat() async -> (RealtimeHarness, ChatViewModel) {
        let harness = RealtimeHarness()
        let chat = SportGroup.groupChatFixture(id: "c", role: .member)
        let room = ChatRoomState.fixture(groupID: "c", messages: [.fixture(id: "m1", groupID: "c")])
        let viewModel = await harness.openChat(for: chat, room: room)
        await harness.store.reload()
        // The first appearance saw the room before Mine listed it; a second look records Mine's copy.
        _ = viewModel.resumeFromMine()
        return (harness, viewModel)
    }
}
