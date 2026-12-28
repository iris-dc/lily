import Foundation
import Testing
@testable import lily

/// When a chat asks for its room's roster: on its first appearance, and again only once the room's standing moved.
/// The role the room is read with follows Mine across a screen that covered the chat.
@MainActor
struct ChatViewModelRosterTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
    private let harness = RealtimeHarness()

    private func openChat() async -> ChatViewModel {
        harness.groups.members = [.fixture()]
        return await harness.openChat(for: group, room: .fixture(messages: [.fixture(id: "m1")]), appear: false)
    }

    /// Back from a profile, the info screen or another tab: the names did not change by that.
    @Test func aSecondAppearWithTheSameRosterStandingAsksForNoRoster() async {
        let viewModel = await openChat()

        await viewModel.appear()
        await viewModel.cancel()
        await viewModel.appear()

        #expect(harness.groups.rosterRequests == ["g"] && viewModel.members.count == 1)
        await viewModel.cancel()
    }

    @Test func theRosterIsReadAgainOnceSomeoneJoined() async {
        let viewModel = await openChat()
        await viewModel.appear()
        let joined = RealtimeEnvelope.memberJoined(groupID: "g",
                                                   member: .fixture(userId: "u-9"),
                                                   memberCount: group.memberCount + 1,
                                                   channelEpoch: 1)
        harness.transport.post(joined, to: .room(groupID: "g", epoch: 1))
        await settle(until: { viewModel.group.memberCount == group.memberCount + 1 })

        await viewModel.cancel()
        await viewModel.appear()

        #expect(harness.groups.rosterRequests == ["g", "g"])
        await viewModel.cancel()
    }

    /// A read that failed read nothing: the next appearance asks again.
    @Test func aRosterThatCouldNotBeReadIsAskedForAgain() async {
        let viewModel = await openChat()
        harness.groups.transientErrors = [AppError.network]

        await viewModel.appear()
        #expect(viewModel.members.isEmpty)
        await viewModel.cancel()
        await viewModel.appear()

        #expect(harness.groups.rosterRequests == ["g", "g"] && viewModel.members.count == 1)
        await viewModel.cancel()
    }

    /// An owner made the caller an admin while a profile covered the chat: back on screen the chat offers what
    /// an admin may do, where it kept the role it was opened with.
    @Test func aCoveredChatAdoptsARoleChangedMeanwhile() async {
        let viewModel = await openChat()
        await viewModel.appear()
        let others = ChatMessage.fixture(id: "m1")
        #expect(!viewModel.canDelete(others))
        await viewModel.cancel()

        harness.groups.result = .success([.fixture(id: "g", channelEpoch: 1, role: .admin)])
        await harness.store.reload()
        await viewModel.appear()

        #expect(viewModel.group.role == .admin && viewModel.canDelete(others), "Delete on another member's line")
        #expect(harness.groups.rosterRequests == ["g", "g"], "the roster's roles moved with it")
        await viewModel.cancel()
    }
}
