import Foundation
import Testing
@testable import lily

/// Replies against the mock backend, in a sibling file because the main suite's body is near the limit.
extension MockChatRepositoryTests {
    /// A reply stores the target's quote as the backend snapshots it, and the Kickers fixture holds one reply already.
    @Test func sendWithReplySnapshotsTheQuote() async throws {
        let repository = makeRepository()
        let rows = try await repository.newest(groupID: kickers).items
        let target = try #require(rows.first { $0.senderName == "Marta" && !$0.isSystem })
        var draft = MessageDraft(clientMessageID: "c-1")
        draft.text = "Count me in"
        draft.replyTo = ReplyQuote(quoting: target, senderName: "Marta")

        let sent = try await repository.send(groupID: kickers, draft)

        let expected = ReplyQuote(messageId: target.id,
                                  senderUserId: target.senderUserId,
                                  senderName: "Marta",
                                  excerpt: target.text)
        #expect(sent.message.replyTo == expected && sent.message.text == "Count me in")
        #expect(try await repository.newest(groupID: kickers).items.last?.replyTo == expected)

        let fixtureReply = try #require(rows.first { $0.replyTo != nil })
        #expect(fixtureReply.text == "I have two sets, bringing both." && fixtureReply.senderUserId == "mock-apple")
        #expect(fixtureReply.replyTo?.excerpt == "Can someone bring bibs?" && fixtureReply.replyTo?.senderName == "Marta")
        #expect(rows.contains { $0.id == fixtureReply.replyTo?.messageId }, "the quoted row is in the room")
    }

    /// A target that is unknown, deleted or below the caller's floor is `REPLY_TARGET_NOT_FOUND`; a system row is the
    /// validation failure the backend answers.
    @Test func sendWithReplyRefusesAGoneTarget() async throws {
        let repository = makeRepository()
        let rows = try await repository.newest(groupID: kickers).items
        let own = try #require(rows.first { $0.senderUserId == "mock-apple" })
        let system = try #require(rows.first { $0.isSystem })
        var draft = MessageDraft(clientMessageID: "c-2")
        draft.text = "hello?"

        draft.replyTo = .fixture(messageId: "nope")
        await #expect(throws: AppError.replyTargetNotFound) { try await repository.send(groupID: kickers, draft) }
        draft.replyTo = ReplyQuote(quoting: system, senderName: system.senderName)
        await #expect(throws: AppError.messageSendFailed) { try await repository.send(groupID: kickers, draft) }

        _ = try await repository.delete(groupID: kickers, messageID: own.id)
        draft.replyTo = ReplyQuote(quoting: own, senderName: "You")
        await #expect(throws: AppError.replyTargetNotFound) { try await repository.send(groupID: kickers, draft) }

        _ = try await repository.clearHistory(groupID: kickers)
        let marta = try #require(rows.first { $0.senderName == "Marta" && !$0.isSystem })
        draft.replyTo = ReplyQuote(quoting: marta, senderName: "Marta")
        await #expect(throws: AppError.replyTargetNotFound) { try await repository.send(groupID: kickers, draft) }
        #expect(try await repository.newest(groupID: kickers).items.isEmpty, "nothing was stored")
    }

    /// Like the backend, which judges a quote at every read: once the original is deleted every page answers the
    /// reply's quote and the pin's note without its words, and the pin is gone.
    @Test func aDeletedOriginalTakesItsWordsOutOfEveryQuoteServed() async throws {
        let repository = makeRepository()
        let padel = MockGroupFixtures.padelID
        let rows = try await repository.newest(groupID: padel).items
        let own = try #require(rows.last { $0.kind == .text })
        var draft = MessageDraft(clientMessageID: "c-3")
        draft.text = "About that"
        draft.replyTo = ReplyQuote(quoting: own, senderName: own.senderName)
        let reply = try await repository.send(groupID: padel, draft).message
        _ = try await repository.pin(groupID: padel, messageID: own.id)
        let before = try await repository.newest(groupID: padel)
        let note = try #require(before.items.last { $0.kind == .messagePinned })
        #expect(note.replyTo?.excerpt == own.text && reply.replyTo?.excerpt == own.text)
        #expect(before.items.allSatisfy { $0.replyTo?.isDeleted != true }, "a fresh room quotes nothing that is gone")

        _ = try await repository.delete(groupID: padel, messageID: own.id)

        let after = try await repository.newest(groupID: padel)
        let gone = ReplyQuote(quoting: own, senderName: own.senderName).withoutWords()
        #expect(after.items.first { $0.id == reply.id }?.replyTo == gone)
        #expect(after.items.first { $0.id == note.id }?.replyTo == gone)
        #expect(!after.pins.contains { $0.messageId == own.id })
        let older = try await repository.older(groupID: padel, before: "~")
        let newer = try await repository.newer(groupID: padel, after: own.id)
        #expect(older.items.first { $0.id == reply.id }?.replyTo == gone)
        #expect(newer.items.first { $0.id == reply.id }?.replyTo == gone)
        let marked = after.items.filter { $0.replyTo?.isDeleted == true }
        #expect(marked.count >= 2 && marked.allSatisfy { $0.replyTo?.messageId == own.id }, "nobody else's quote")
    }
}
