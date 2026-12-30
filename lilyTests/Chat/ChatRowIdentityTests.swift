import Foundation
import Testing
@testable import lily

/// A client id is its sender's alone: the backend deduplicates it per sender, so two members' messages may
/// carry the same one, and both are real. The transcript draws the caller's own message under its client id,
/// the id of the bubble it replaces, and anybody else's under its own id; only the caller's own stored row
/// stands for an unsent bubble.
@MainActor
struct ChatRowIdentityTests {
    private let mine = ChatMessage.fixture(id: "m1", senderUserID: "u-1", senderName: "Me", clientMessageID: "c-1")
    /// Marta's message under the client id the caller's carries.
    private let hers = ChatMessage.fixture(id: "m2", clientMessageID: "c-1")

    /// The rows the caller `u-1` sees, the day chips left out.
    private func rows(_ messages: [ChatMessage], pending: [PendingMessage] = []) -> [ChatRow] {
        ChatTimeline.rows(ChatTimeline.Input(messages: messages, pending: pending, currentUserID: "u-1")).filter { row in
            if case .day = row { false } else { true }
        }
    }

    @Test func twoSendersRowsUnderOneClientIDAreTwoRows() {
        let ids = rows([mine, hers]).map(\.id)

        #expect(ids == ["c-1", "m2"], "the caller's under the id its bubble had, hers under her message's own")
        #expect(ChatRoomState.fixture(messages: [mine, hers]).messages == [mine, hers], "and neither repeats the other")
        #expect(mine.rowID(isOwn: true) == "c-1" && mine.rowID(isOwn: false) == "m1")
        #expect(ChatMessage.fixture(id: "m3", senderUserID: "u-1").rowID(isOwn: true) == "m3", "no client id, its own")
    }

    /// The echo of the caller's send lands as a stored row under the id the unsent bubble stood under, whether
    /// or not another member's row carries the same client id: the row changes, it neither leaves nor arrives.
    @Test func aRowsIdentityDoesNotChangeWhenItsEchoLands() {
        let unsent = PendingMessage(draft: MessageDraft(clientMessageID: "c-1"), sentAt: hers.sentAt)
        let echo = ChatMessage.fixture(id: "m3", senderUserID: "u-1", senderName: "Me", clientMessageID: "c-1")

        let before = rows([hers], pending: [unsent])
        let after = rows([hers, echo], pending: [unsent])

        #expect(before.map(\.id) == ["m2", "c-1"] && after.map(\.id) == before.map(\.id))
        #expect(after.map(\.messageID) == ["m2", "m3"], "a quote still finds each row by its stored id")
    }

    /// Another member's row under the id of an unsent bubble is no stored form of it: the bubble stays, beside
    /// that row, until the caller's own message is there.
    @Test func onlyTheCallersOwnRowStandsForAnUnsentBubble() {
        let unsent = PendingMessage(draft: MessageDraft(clientMessageID: "c-1"), sentAt: hers.sentAt)

        let beside = rows([hers], pending: [unsent])
        let landed = rows([mine, hers], pending: [unsent])

        #expect(beside.map(\.id) == ["m2", "c-1"] && beside.map(\.isOwn) == [false, true])
        guard case .pending = beside[1], case .message = landed[0] else {
            Issue.record("expected the bubble beside her row, and the stored message in its place")
            return
        }
        #expect(landed.map(\.id) == ["c-1", "m2"], "the bubble gave way to the caller's own row alone")
    }

    /// The backend stores a send under an id another member used as the caller's own new message. The answer
    /// replaces the bubble in place, beside her row: two rows, each under its own identity.
    @Test func aSendUnderAnIDAnotherMemberUsedLandsAsTheCallersOwnRowBesideHers() async {
        let harness = RealtimeHarness()
        let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [hers]), appear: false)
        viewModel.draft = MessageDraft(clientMessageID: "c-1")
        viewModel.draft.text = "hello"

        await viewModel.send()

        #expect(viewModel.pending.isEmpty && harness.errorCenter.current == nil && harness.chat.sentDrafts.count == 1)
        #expect(viewModel.room.messages.map(\.id) == ["m2", "sent-1"])
        #expect(viewModel.room.messages.map(\.clientMessageId) == ["c-1", "c-1"], "one client id, two senders")
        let ids = viewModel.rows.filter { if case .day = $0 { false } else { true } }.map(\.id)
        #expect(ids == ["m2", "c-1"], "hers under her message's id, the caller's under the id its bubble had")
    }

    /// A send whose answer never came is settled by a read of the room. Her row under the bubble's id settles
    /// nothing: the bubble stays failed with Retry, and the failure is told.
    @Test func anotherMembersRowUnderABubblesIDRetiresNoBubble() async throws {
        let harness = RealtimeHarness()
        let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [.fixture(id: "m0")]), appear: false)
        harness.chat.sendErrors = [AppError.network]
        harness.chat.newerPages = [.fixture([hers])]
        viewModel.draft = MessageDraft(clientMessageID: "c-1")
        viewModel.draft.text = "hello"

        await viewModel.send()

        let bubble = try #require(viewModel.pending.first)
        #expect(bubble.clientMessageID == "c-1" && bubble.hasFailed && bubble.canRetry)
        #expect(viewModel.room.messages.map(\.id) == ["m0", "m2"] && viewModel.landedBubbleIDs.isEmpty)
        #expect(harness.errorCenter.current?.error == .network)
    }

    /// The caller's own row under the bubble's id is what settles it, with her row under the same id beside it.
    @Test func theCallersOwnRowUnderABubblesIDRetiresItBesideAnothers() async throws {
        let harness = RealtimeHarness()
        let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [.fixture(id: "m0")]), appear: false)
        let own = ChatMessage.fixture(id: "m3", senderUserID: TestFixtures.user.id, senderName: "Me", clientMessageID: "c-1")
        harness.chat.sendErrors = [AppError.network]
        harness.chat.newerPages = [.fixture([hers, own])]
        viewModel.draft = MessageDraft(clientMessageID: "c-1")
        viewModel.draft.text = "hello"

        await viewModel.send()

        #expect(viewModel.pending.isEmpty && harness.errorCenter.current == nil)
        #expect(viewModel.room.messages.map(\.id) == ["m0", "m2", "m3"])
    }
}
