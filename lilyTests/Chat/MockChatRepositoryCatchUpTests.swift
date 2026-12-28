import Foundation
import Testing
@testable import lily

/// The mock's mirror of the backend's later chat rules: a catch-up page names what was deleted since its
/// watermark, and a send by somebody no longer in the room is the outsider's refusal, a repeat included.
extension MockChatRepositoryTests {
    @Test func aCatchUpPageNamesWhatWasDeletedSinceItsWatermark() async throws {
        let repository = makeRepository()
        let page = try await repository.newest(groupID: kickers).items
        let own = try #require(page.first { $0.senderUserId == "mock-apple" })
        let watermark = try #require(page.last?.id)
        let quiet = try await repository.newer(groupID: kickers, after: watermark)
        #expect(quiet.deletedIds?.isEmpty == true && !quiet.deletesTruncated, "nothing deleted is an empty list, not silence")

        _ = try await repository.delete(groupID: kickers, messageID: own.id)
        _ = try await repository.delete(groupID: kickers, messageID: own.id)
        let sent = try await repository.send(groupID: kickers, line("hi", id: "c-1"))

        let after = try await repository.newer(groupID: kickers, after: watermark)
        #expect(after.deletedIds == [own.id], "named once, though the row lies below the page")
        #expect(after.items == [sent.message] && !after.deletesTruncated)
        let later = try await repository.newer(groupID: kickers, after: sent.message.id)
        #expect(later.deletedIds?.isEmpty == true, "a delete from before the watermark is not named again")
    }

    /// Only a catch-up says what was deleted; a history page carries neither key.
    @Test func aHistoryPageSaysNothingOfDeletes() async throws {
        let repository = makeRepository()
        let page = try await repository.newest(groupID: kickers).items
        let own = try #require(page.first { $0.senderUserId == "mock-apple" })
        _ = try await repository.delete(groupID: kickers, messageID: own.id)

        let last = try #require(page.last?.id)
        let newest = try await repository.newest(groupID: kickers)
        let older = try await repository.older(groupID: kickers, before: last)

        #expect(newest.deletedIds == nil && older.deletedIds == nil && !newest.deletesTruncated && !older.deletesTruncated)
    }

    @Test func moreDeletesThanAPageNamesAreCutAndSaidSo() async throws {
        let repository = makeRepository()
        let watermark = try #require(try await repository.newest(groupID: kickers).items.last?.id)
        let cap = AppConfig.Chat.mockDeletedIDsPerPage
        var sent: [String] = []
        for number in 0...cap {
            let stored = try await repository.send(groupID: kickers, line("line \(number)", id: "c-\(number)"))
            sent.append(stored.message.id)
        }
        for id in sent { _ = try await repository.delete(groupID: kickers, messageID: id) }

        let page = try await repository.newer(groupID: kickers, after: watermark)

        #expect(page.deletedIds == Array(sent.prefix(cap)), "the oldest deletes")
        #expect(page.deletesTruncated, "and the word that some are missing")
    }

    /// A delete below the caller's floor is of a message they no longer have: not named.
    @Test func aDeleteBelowTheCallersFloorIsNotNamed() async throws {
        let repository = makeRepository()
        let runners = MockGroupFixtures.runnersID
        let page = try await repository.newest(groupID: runners).items
        let others = try #require(page.first { $0.senderUserId != "mock-apple" && !$0.isSystem })
        let watermark = try #require(page.last?.id)
        _ = try await repository.delete(groupID: runners, messageID: others.id)

        _ = try await repository.clearHistory(groupID: runners)

        #expect(try await repository.newer(groupID: runners, after: watermark).deletedIds?.isEmpty == true)
    }

    /// Like the backend: whoever left answers as an outsider does, for a new line and for a repeat of one they
    /// stored while they were in (which used to answer the stored message).
    @Test func aSendBySomebodyNoLongerInTheRoomIsRefusedARepeatIncluded() async throws {
        let repository = makeRepository()
        let closed = MockGroupChatFixtures.fridayPadelID

        for (room, refusal) in [(kickers, AppError.notAMember), (closed, AppError.groupNotFound)] {
            let stored = line("on my way", id: "c-1")
            _ = try await repository.send(groupID: room, stored)
            _ = try await groups.leave(id: room)

            await #expect(throws: refusal) { try await repository.send(groupID: room, stored) }
            await #expect(throws: refusal) { try await repository.send(groupID: room, line("still here?", id: "c-2")) }
            var poll = MessageDraft(clientMessageID: "c-3")
            poll.poll = PollDraft(question: "Tuesday?", options: ["Yes", "No"])
            #expect(poll.poll?.isValid == true)
            await #expect(throws: refusal) { try await repository.send(groupID: room, poll) }
        }
    }

    private func line(_ text: String, id: String) -> MessageDraft {
        var message = MessageDraft(clientMessageID: id)
        message.text = text
        return message
    }
}
