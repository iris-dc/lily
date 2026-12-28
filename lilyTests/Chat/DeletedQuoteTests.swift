import Foundation
import Testing
@testable import lily

/// What a deleted message said is shown nowhere: the backend answers a quote of it without words, and the quotes
/// and the pin this device held from before are marked when it hears of the delete, whether or not it holds the
/// message itself.
@MainActor
struct DeletedQuoteTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
    private let original = ChatMessage.fixture(id: "m1", text: "Bring the balls")
    private let quote = ReplyQuote(messageId: "m1", senderUserId: "u-2", senderName: "Marta", excerpt: "Bring the balls")
    private var reply: ChatMessage {
        .fixture(id: "m5", senderUserID: "u-3", senderName: "Jonas", text: "On it", replyTo: quote)
    }
    private var note: ChatMessage {
        .fixture(id: "m6", senderUserID: "u-3", senderName: "Jonas", kind: .messagePinned, replyTo: quote)
    }

    // MARK: The wire

    @Test func aQuoteOfAGoneMessageDecodesWithoutItsWords() throws {
        let message = try ContractSamples.decode(ChatMessage.self, from: ContractSamples.replyToGoneMessage)
        let gone = try #require(message.replyTo)

        #expect(gone.isDeleted && gone.excerpt == nil && gone.attachmentKind == nil && gone.kind == .text)
        #expect(gone.messageId == "01J8ZK7Q9X2M4N6P8R0T2V4W6Y" && gone.senderName == "Jonas")
        #expect(gone.displayText == "Message deleted")
        let live = try #require(try ContractSamples.decode(ChatMessage.self, from: ContractSamples.replyMessage).replyTo)
        #expect(!live.isDeleted && live.deleted == nil && live.withoutWords() == gone)
    }

    /// `deleted` is written only when true, as the backend writes it, and a quote without the key is a live one.
    @Test func theKeyIsThereOnlyForAGoneMessage() throws {
        let written: [String: Any] = try ContractSamples.jsonObject(of: quote)
        #expect(written["deleted"] == nil && written["excerpt"] as? String == "Bring the balls")
        let gone: [String: Any] = try ContractSamples.jsonObject(of: quote.withoutWords())
        #expect(gone["deleted"] as? Bool == true && gone["excerpt"] == nil && gone["attachmentKind"] == nil)

        let photo = ReplyQuote(messageId: "m", senderUserId: "u", senderName: "M", attachmentKind: .image)
        #expect(photo.withoutWords().attachmentKind == nil && photo.withoutWords().displayText == "Message deleted")
        let poll = ReplyQuote(messageId: "m", senderUserId: "u", senderName: "M", excerpt: "When?", kind: .poll)
        #expect(poll.withoutWords().kind == .poll && poll.withoutWords().displayText == "Message deleted")
        #expect(quote.withoutWords().withoutWords() == quote.withoutWords())
    }

    // MARK: The room

    /// The delete the backend announced: every held quote of the message and its pin are marked, the message itself
    /// not being here.
    @Test func anAnnouncedDeleteMarksTheHeldQuotesAndThePinOfAMessageNotHeld() {
        var room = ChatRoomState.fixture(messages: [.fixture(id: "m4"), reply, note])
        room.applyPins([.fixture(messageId: "m1"), .fixture(messageId: "m4")])

        room.applyDeleted(id: "m1")

        #expect(!room.contains(id: "m1") && room.isDeleted(id: "m1"))
        #expect(room.messages.map(\.id) == ["m4", "m5", "m6"])
        #expect(room.messages[1].replyTo == quote.withoutWords() && room.messages[1].text == "On it")
        #expect(room.messages[2].replyTo == quote.withoutWords() && room.messages[2].kind == .messagePinned)
        #expect(room.pins.map(\.messageId) == ["m4"])
        #expect(room.messages[0] == .fixture(id: "m4"), "a row that quotes nothing is left alone")
    }

    /// The same when the message is held, and a quote of another message keeps its words.
    @Test func anAnnouncedDeleteOfAHeldMessageLeavesOtherQuotesAlone() {
        let other = ChatMessage.fixture(id: "m7", replyTo: .fixture(messageId: "m4", excerpt: "hello"))
        var room = ChatRoomState.fixture(messages: [original, .fixture(id: "m4"), reply, other])

        room.applyDeleted(id: "m1")

        #expect(room.messages.first?.isDeleted == true && room.messages.first?.text == nil)
        #expect(room.messages[2].replyTo?.isDeleted == true && room.messages[2].replyTo?.excerpt == nil)
        #expect(room.messages[3] == other)
    }

    /// A tombstone a page or a live line brings is the backend's word too.
    @Test func aTombstoneTheBackendSentTakesTheWordsOutOfTheQuotesHeld() {
        var room = ChatRoomState.fixture(messages: [original, reply])
        room.applyPins([.fixture(messageId: "m1")])

        room.applyNewer(.fixture([original.markingDeleted()]))

        #expect(room.messages.map(\.isDeleted) == [true, false])
        #expect(room.messages[1].replyTo == quote.withoutWords())

        var late = ChatRoomState.fixture(messages: [reply])
        late.insert(original.markingDeleted())
        #expect(late.messages.last?.replyTo == quote.withoutWords(), "a tombstone that arrives after the reply")
    }

    /// A row already held takes the quote a page answers without words; one answered with words changes nothing.
    @Test func aHeldReplyTakesTheGoneQuoteAPageBrings() {
        var room = ChatRoomState.fixture(messages: [reply])

        room.applyNewer(.fixture([reply]))
        #expect(room.messages == [reply])

        room.applyNewer(.fixture([reply.withholdingQuotedWords()]))
        #expect(room.messages.map(\.replyTo) == [quote.withoutWords()] && room.messages.first?.text == "On it")
        #expect(!room.isDeleted(id: "m1"), "the page said nothing of the message itself")

        room.applyNewer(.fixture([reply]))
        #expect(room.messages.first?.replyTo?.isDeleted == true, "an older answer does not bring the words back")
    }

    /// A delete shown ahead of the backend's answer marks nothing for good: refused, everything is as it was.
    @Test func aDeleteShownAheadKeepsTheWordsForTheRestore() {
        var room = ChatRoomState.fixture(messages: [original, reply])
        room.applyPins([.fixture(messageId: "m1")])

        room.markDeleted(id: "m1")
        #expect(room.isDeleted(id: "m1") && room.messages[1].replyTo == quote && room.pins.count == 1)

        room.restore(original)
        #expect(room.messages == [original, reply] && room.pins.count == 1 && !room.isDeleted(id: "m1"))
    }

    // MARK: The open chat

    /// The bubble's quote reads deleted by the quote's own word, with no tombstone in the room.
    @Test func aQuoteAnsweredAsGoneReadsDeleted() async {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [reply.withholdingQuotedWords()]))

        #expect(viewModel.quoteIsDeleted(quote.withoutWords()) && !viewModel.quoteIsDeleted(quote))
        #expect(!viewModel.room.isDeleted(id: "m1"))
    }

    /// A live `message_deleted` for a message this device never loaded: the reply's quote and the pin's note read
    /// deleted, and the pin leaves the bar.
    @Test func aLiveDeleteOfAMessageNotHeldMarksTheQuoteTheNoteAndThePin() async {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [reply, note]))
        viewModel.mutateRoom { $0.applyPins([.fixture(messageId: "m1")]) }
        #expect(viewModel.pins.count == 1 && viewModel.systemText(for: note) == "Jonas pinned «Bring the balls»")

        harness.transport.post(.messageDeleted(groupID: "g", id: "m1"), to: .room(groupID: "g", epoch: 1))
        await settle(until: { harness.cache.room(for: "g")?.isDeleted(id: "m1") == true })

        let held = harness.cache.room(for: "g")
        #expect(held?.messages.map(\.replyTo) == [quote.withoutWords(), quote.withoutWords()])
        #expect(held?.pins.isEmpty == true && viewModel.pins.isEmpty)
        #expect(viewModel.room.messages.last.map { viewModel.systemText(for: $0) } == "Jonas pinned «Message deleted»")
        #expect(viewModel.room.messages.first?.replyTo.map(viewModel.quoteIsDeleted) == true)
    }

    /// The caller's own delete: marked ahead of the answer for the eye, for good once the backend answered.
    @Test func theCallersDeleteTakesTheWordsOutOnceAnswered() async {
        let harness = RealtimeHarness()
        let mine = ChatMessage.fixture(id: "m1", senderUserID: TestFixtures.user.id)
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [mine, reply, note]))
        viewModel.mutateRoom { $0.applyPins([.fixture(messageId: "m1")]) }
        let own = viewModel.room.messages[0]

        await viewModel.delete(own)

        #expect(harness.chat.deletedMessageIDs == ["m1"] && harness.errorCenter.current == nil)
        #expect(viewModel.room.messages.map(\.replyTo) == [nil, quote.withoutWords(), quote.withoutWords()])
        #expect(viewModel.room.pins.isEmpty)
        #expect(viewModel.systemText(for: viewModel.room.messages[2]) == "Jonas pinned «Message deleted»")
    }

    /// A delete the backend answers as "no such message": somebody was first, and the words go just the same.
    @Test func aDeleteOfAMessageAlreadyGoneTakesTheWordsOutToo() async {
        let harness = RealtimeHarness()
        let mine = ChatMessage.fixture(id: "m1", senderUserID: TestFixtures.user.id)
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [mine, reply]))
        viewModel.mutateRoom { $0.applyPins([.fixture(messageId: "m1")]) }
        harness.chat.deleteError = AppError.messageNotFound

        await viewModel.delete(viewModel.room.messages[0])

        #expect(viewModel.room.isDeleted(id: "m1") && viewModel.room.pins.isEmpty)
        #expect(viewModel.room.messages.last?.replyTo == quote.withoutWords())
    }

    /// Refused, the message is back and so is everything that quoted it; while the request was out the quote and
    /// the note already read deleted.
    @Test func aRefusedDeleteBringsTheWordsBack() async {
        let harness = RealtimeHarness()
        let mine = ChatMessage.fixture(id: "m1", senderUserID: TestFixtures.user.id)
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [mine, reply, note]))
        viewModel.mutateRoom { $0.applyPins([.fixture(messageId: "m1")]) }
        let own = viewModel.room.messages[0]
        harness.chat.deleteError = AppError.network
        harness.chat.holdsRequests = true

        let deleting = Task { await viewModel.delete(own) }
        await settle(until: { viewModel.room.isDeleted(id: "m1") })
        #expect(viewModel.quoteIsDeleted(quote) && viewModel.pins.isEmpty, "shown ahead of the answer")
        #expect(viewModel.systemText(for: note) == "Jonas pinned «Message deleted»")
        #expect(viewModel.room.messages[1].replyTo == quote, "nothing is marked for good before the backend answers")
        harness.chat.releaseRequests()
        await deleting.value

        #expect(harness.errorCenter.current?.error == .network)
        #expect(viewModel.room.messages == [own, reply, note] && viewModel.pins.count == 1)
        #expect(!viewModel.quoteIsDeleted(quote) && viewModel.systemText(for: note) == "Jonas pinned «Bring the balls»")
    }
}
