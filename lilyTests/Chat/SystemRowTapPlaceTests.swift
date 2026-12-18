import SwiftUI
import Testing
@testable import lily

/// A tapped system row fetches the game it leads to first. The page is for the caller who tapped, while they
/// still look at the chat they tapped in: fetched after they went back it would be pushed over the list, and
/// after their session it would wait on the stack for whoever signs in next.
@MainActor
struct SystemRowTapPlaceTests {
    private typealias Leave = @MainActor (AppNavigation) -> Void

    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
    private let systemRow = ChatMessage.fixture(id: "s1", senderName: "Marta", kind: .eventCreated, text: nil, eventID: "e")
    private let game = SportEvent.fixture(id: "e", title: "Sunday 5-a-side")

    /// The chat, with the game its system row leads to served.
    private func makeChat() async -> (harness: RealtimeHarness, viewModel: ChatViewModel) {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [.fixture(id: "m1")]), appear: false)
        harness.events.result = .success([game])
        return (harness, viewModel)
    }

    /// A shell with the chat open on the Chats stack.
    private func makeShell() -> AppNavigation {
        let navigation = AppNavigation()
        navigation.open(chat: group)
        return navigation
    }

    @Test func theGameBehindATappedRowOpensForTheCallerWhoStayed() async {
        let (harness, viewModel) = await makeChat()
        let navigation = makeShell()
        let places = ShellPlaceKeeper(over: navigation, identity: harness.identity, logger: harness.logger)
        #expect(navigation.selectedTab == .chat && navigation.chatPath.count == 1, "the premise: the chat is on the stack")

        #expect(await viewModel.destination(for: systemRow, heldBy: places) == .event(game))
    }

    @Test func theGameBehindATappedRowIsNotOpenedOnceTheCallerMovedOn() async {
        let leaves: [(name: String, leave: Leave)] = [
            ("went back to the list", { $0.chatPath = NavigationPath() }),
            ("chose another tab", { $0.selectedTab = .home }),
            ("their session ended", { $0.sessionDidEnd() })
        ]
        for (name, leave) in leaves {
            let (harness, viewModel) = await makeChat()
            let navigation = makeShell()
            let places = ShellPlaceKeeper(over: navigation, identity: harness.identity, logger: harness.logger)
            harness.events.holdsRequests = true

            let opening = Task { await viewModel.destination(for: systemRow, heldBy: places) }
            await settle(until: { harness.events.isHolding })
            leave(navigation)
            harness.events.releaseRequests()

            #expect(await opening.value == nil, "\(name): the game's page was handed on to be opened")
            #expect(harness.events.fetchedEventIDs == ["e"], "the premise, \(name): the game was fetched")
        }
    }
}
