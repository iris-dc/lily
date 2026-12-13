import Foundation
import Testing
@testable import lily

/// The chat circle on a request for a pack: the Coaching pane's own way to a conversation, taken by the person
/// who asked, since a pack has no booking to open it from.
@MainActor
struct CoachingPackChatTests {
    private typealias Harness = CoachingDashboardHarness

    private let harness = Harness()

    /// The person who asks for a pack is written to by the rule a session's card has, and what the circle
    /// opens is handed on for the tab's stack.
    @Test func theCircleOpensTheConversationWithWhoeverAsksForThePack() async {
        let row = CoachingPackRow(harness.seedPackRequest("pack"))
        let viewModel = harness.makeViewModel()
        #expect(row.client.id == Harness.piotrID && viewModel.offersChat(with: row.client))
        #expect(!harness.makeViewModel(messaging: NoChatMessaging()).offersChat(with: row.client), "nobody to write to")

        await viewModel.openChat(with: row.client)

        #expect(harness.conversations.startedWith == [Harness.piotrID])
        #expect(harness.opened.values.count == 1 && harness.opened.values.first == harness.conversations.result)
        let line = "opened from the card of user \(Harness.piotrID)"
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: line) == 1)
    }

    /// The pane has one way to a conversation: while a session's card is opening one, a tap on a pack
    /// request's circle is dropped, and the circle is free again once that one is open.
    @Test func aTapWhileASessionsConversationIsOpeningIsDropped() async {
        let session = harness.seed("piotr", "2026-12-08", "18:00")
        let row = CoachingPackRow(harness.seedPackRequest("pack"))
        let viewModel = harness.makeViewModel()
        let conversations = harness.conversations

        conversations.holdsRequests = true
        let first = Task { await viewModel.openChat(with: session) }
        await settle(until: { conversations.isHolding })
        await viewModel.openChat(with: row.client)
        conversations.releaseRequests()
        await first.value
        #expect(conversations.startedWith.count == 1 && harness.opened.values.count == 1, "one at a time, whichever card asks")

        await viewModel.openChat(with: row.client)
        #expect(conversations.startedWith.count == 2 && harness.opened.values.count == 2)
    }

    /// Someone whose account is gone takes no message, and a start that failed was reported by the starter:
    /// nothing is handed on either way.
    @Test func nothingOpensForADeletedAccountOrAfterAStartThatFailed() async {
        let viewModel = harness.makeViewModel()
        let gone = SessionCounterpart(id: "u-gone", name: AppBranding.DeletedUser.name, isDeleted: true)
        #expect(!viewModel.offersChat(with: gone))
        await viewModel.openChat(with: gone)
        #expect(harness.conversations.startedWith.isEmpty && harness.opened.values.isEmpty)

        harness.conversations.result = nil
        await viewModel.openChat(with: CoachingPackRow(harness.seedPackRequest("pack")).client)
        #expect(harness.conversations.startedWith == [Harness.piotrID] && harness.opened.values.isEmpty)
    }
}
