import Foundation
import Testing
@testable import lily

/// A failed bubble offers Retry only where another try of the same message can go through. Refusals no repeat
/// changes (the room takes no attachment of that kind or size, or no poll) leave it Delete alone, under a sentence
/// that says why; a room the sender is out of takes the bubble with it; every other failure keeps Retry. What a
/// message says is never a reason: nothing judges its words.
@MainActor
struct ChatViewModelDeadEndTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)

    /// A chat whose one message was sent and failed with `errors`, one for each request the send made.
    private func failedSend(with errors: [AppError]) async -> (RealtimeHarness, ChatViewModel) {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [.fixture(id: "m1")]))
        viewModel.draft.text = "hello"
        harness.chat.sendErrors = errors
        await viewModel.send()
        return (harness, viewModel)
    }

    @Test(arguments: [AppError.attachmentTypeNotAllowed, .attachmentTooLarge(caps: .group), .pollsNotAllowed])
    func aRefusalNoRepeatChangesLeavesDeleteAlone(refusal: AppError) async throws {
        let (harness, viewModel) = await failedSend(with: [refusal])
        let bubble = try #require(viewModel.pending.first)

        #expect(bubble.hasFailed && !bubble.canRetry && bubble.deadEnd == .refused)
        #expect(harness.errorCenter.current?.error == refusal, "the popup says why, once")
        #expect(AppBranding.Chat.failedHint(for: bubble) == AppBranding.Chat.deadEndHint(.refused))

        await viewModel.retry(bubble)
        #expect(harness.chat.sentDrafts.count == 1 && viewModel.pending.map(\.state) == [.failed], "a tap sends nothing")

        viewModel.discard(bubble)
        #expect(viewModel.pending.isEmpty)
    }

    /// A bubble that cannot go again still gives its words: they go to the pasteboard, to be sent another way; a
    /// bubble without words (pictures alone, a poll) has none to give.
    @Test func aFailedBubblesWordsCanBeCopied() async throws {
        let (harness, viewModel) = await failedSend(with: [.attachmentTypeNotAllowed])
        let bubble = try #require(viewModel.pending.first)

        viewModel.copyWords(of: bubble)
        #expect(harness.pasteboard.copied == ["hello"])

        var poll = MessageDraft()
        poll.poll = PollDraft(question: "Which court?", options: ["1", "3"])
        viewModel.copyWords(of: PendingMessage(draft: poll, sentAt: harness.clock.now))
        #expect(harness.pasteboard.copied == ["hello"])
    }

    /// A send refused because the sender is out of the room, or the room is gone: the popup says so, the room is
    /// dropped everywhere and its unsent messages go with it, so none is left to offer Delete in a room that may
    /// take the sender back.
    @Test(arguments: [AppError.notAMember, .groupNotFound])
    func aRoomTheSenderIsOutOfTakesTheBubbleWithIt(refusal: AppError) async {
        let (harness, viewModel) = await failedSend(with: [refusal])

        #expect(viewModel.pending.isEmpty && harness.outbox.messages(in: "g").isEmpty && viewModel.isGone)
        #expect(harness.errorCenter.current?.error == refusal && harness.cache.room(for: "g") == nil)
        #expect(PendingMessage.DeadEnd(refusal) == nil)
    }

    /// What may pass on another try keeps Retry: a lost race, a lost connection or a fault whose outcome was read
    /// back, a throttle, a switch an operator turns back on, a suspension that is lifted. A second lost race is the
    /// send's own failure, so it takes two.
    @Test(arguments: [[AppError.tryAgain, .tryAgain], [.network], [.messageSendFailed], [.unknown],
                      [.attachmentsDisabled], [.accountSuspended], [.tryAgainLater(retryAfter: 60)]])
    func aFailureAnotherTryMayPassKeepsRetry(errors: [AppError]) async throws {
        let (harness, viewModel) = await failedSend(with: errors)
        let bubble = try #require(viewModel.pending.first)
        let sends = harness.chat.sentDrafts.count

        #expect(bubble.hasFailed && bubble.canRetry && bubble.deadEnd == nil)
        #expect(AppBranding.Chat.failedHint(for: bubble) == AppBranding.Chat.failedHint)

        await viewModel.retry(bubble)
        #expect(harness.chat.sentDrafts.count == sends + 1 && viewModel.pending.isEmpty)
    }

    /// A dead end stays one whatever a later failure says, and the hints are a sentence each.
    @Test func aDeadEndIsForGoodAndEachHintIsItsOwn() {
        var message = PendingMessage(draft: MessageDraft(), sentAt: .now)
        message.fail(for: .refused)
        message.fail()
        #expect(!message.canRetry && message.deadEnd == .refused)

        let hints = [AppBranding.Chat.failedHint, AppBranding.Chat.filesGoneHint, AppBranding.Chat.deadEndHint(.refused)]
        #expect(Set(hints).count == hints.count && hints.allSatisfy { $0.hasPrefix("Not sent.") })
        #expect(PendingMessage.DeadEnd(.attachmentNotFound) == nil && PendingMessage.DeadEnd(.replyTargetNotFound) == nil)
        #expect(PendingMessage.DeadEnd(.rateLimited(retryAfter: 9)) == nil && PendingMessage.DeadEnd(.sessionExpired) == nil)
    }
}
