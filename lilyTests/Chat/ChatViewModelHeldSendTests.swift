import Foundation
import Testing
@testable import lily

/// A send whose attachment an earlier request of the same send still holds: the backend answers `TRY_AGAIN` with
/// the seconds to wait (`Retry-After`). The send waits them out once when they are few and repeats; still held, or
/// asked to wait longer than the app sits out, the bubble fails with Retry under a sentence that is true: the
/// earlier try is still going through. The wait is the injected sleep's, held here so each case decides what
/// happens during it: a chat that was cleared, a room the caller left and a session that ended send nothing more.
/// A stop that was lost would leave the send on the held sleep for ever: the time limit makes that a failure.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ChatViewModelHeldSendTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
    private static let wait = Duration.seconds(12)

    private func makeOpenChat() async -> (RealtimeHarness, ChatViewModel) {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [.fixture(id: "m1")]))
        viewModel.draft.text = "hello"
        viewModel.attachments.add(imageData: Data(repeating: 1, count: 300))
        await settle(until: { viewModel.canSend })
        return (harness, viewModel)
    }

    /// A send answered "held, come back in twelve seconds", now sitting that wait out.
    private struct WaitingSend {
        let harness: RealtimeHarness
        let viewModel: ChatViewModel
        let send: Task<Void, Never>
    }

    private func makeWaitingSend() async -> WaitingSend {
        let (harness, viewModel) = await makeOpenChat()
        harness.chat.sendErrors = [AppError.tryAgainLater(retryAfter: 12)]
        let send = Task { await viewModel.send() }
        await settle(until: { harness.sleep.held.contains(Self.wait) })
        return WaitingSend(harness: harness, viewModel: viewModel, send: send)
    }

    private func endTheWait(of harness: RealtimeHarness) {
        harness.sleep.release(where: { $0 == Self.wait })
    }

    /// A short wait is sat out and the same send goes again: same client id, same uploads, no ticket, no popup.
    @Test func aShortWaitIsSatOutAndTheSameSendRepeated() async {
        let waiting = await makeWaitingSend()
        let (harness, viewModel, send) = (waiting.harness, waiting.viewModel, waiting.send)
        #expect(harness.chat.sentDrafts.count == 1 && viewModel.pending.map(\.state) == [.sending], "nothing repeats yet")

        endTheWait(of: harness)
        await send.value

        let sent = harness.chat.sentDrafts
        #expect(sent.count == 2 && Set(sent.map(\.clientMessageID)).count == 1)
        #expect(sent.map { $0.payload.attachments?.map(\.attachmentId) } == [["att-1"], ["att-1"]], "the same uploads")
        #expect(harness.chat.uploadRequests.count == 1 && viewModel.pending.isEmpty && harness.errorCenter.current == nil)
        #expect(harness.chatLogs(.info).mentioning("group g", "held by an earlier request").count == 1)
    }

    /// Still held after the wait: one repeat and no more. The bubble fails with Retry, the popup says the earlier
    /// try is still going through under a title that agrees with the bubble, and the line is a warning: a state,
    /// not a fault.
    @Test func aSendStillHeldAfterTheWaitFailsWithRetryAndATrueSentence() async throws {
        let waiting = await makeWaitingSend()
        let (harness, viewModel, send) = (waiting.harness, waiting.viewModel, waiting.send)
        let held = AppError.tryAgainLater(retryAfter: 12)
        harness.chat.sendErrors = [held]

        endTheWait(of: harness)
        await send.value

        let bubble = try #require(viewModel.pending.first)
        #expect(harness.chat.sentDrafts.count == 2 && bubble.hasFailed && bubble.canRetry && !bubble.needsUpload)
        #expect(harness.sleep.requested.filter { $0 == Self.wait }.count == 1, "one wait, not one for each refusal")
        let shown = try #require(harness.errorCenter.current)
        #expect(shown.error == held && ErrorMessageMapper.message(for: shown.error).title == "Not sent yet")
        #expect(harness.chatLogs(.warning).mentioning("Send failed in group g").count == 1)
        #expect(harness.chatLogs(.error).isEmpty)

        await viewModel.retry(bubble)
        #expect(viewModel.pending.isEmpty && harness.chat.uploadRequests.count == 1, "Retry sends the same uploads")
    }

    /// A wait longer than the app sits out is not waited for: the send fails at once, with Retry, and the popup
    /// names the wait.
    @Test func aLongWaitFailsTheSendAtOnce() async throws {
        let (harness, viewModel) = await makeOpenChat()
        harness.chat.sendErrors = [AppError.tryAgainLater(retryAfter: 60)]

        await viewModel.send()

        let bubble = try #require(viewModel.pending.first)
        #expect(harness.chat.sentDrafts.count == 1 && bubble.hasFailed && bubble.canRetry)
        #expect(!harness.sleep.requested.contains(.seconds(60)))
        #expect(harness.errorCenter.current.map { ErrorMessageMapper.message(for: $0.error).body }
            == "An earlier try is still going through. Try again in about a minute.")
    }

    /// Clear chat during the wait drops the bubble and ends the wait with it: nothing is sent for a message the
    /// user cleared away, and nothing is reported.
    @Test func clearingTheChatDuringTheWaitSendsNothingMore() async {
        let waiting = await makeWaitingSend()
        let (harness, viewModel, send) = (waiting.harness, waiting.viewModel, waiting.send)

        #expect(await harness.clearer.clear(group) != nil)
        await send.value

        #expect(harness.chat.sentDrafts.count == 1 && viewModel.pending.isEmpty && harness.errorCenter.current == nil)
        #expect(!harness.sleep.held.contains(Self.wait), "the wait ended with the bubble")
    }

    /// The session's end does the same: no request goes out without a session, so no "Session expired" popup
    /// answers a sign-out the user asked for.
    @Test func signingOutDuringTheWaitSendsNothingAndShowsNoPopup() async {
        let waiting = await makeWaitingSend()
        let (harness, viewModel, send) = (waiting.harness, waiting.viewModel, waiting.send)

        harness.identity.currentUserID = nil
        harness.outbox.sessionDidEnd()
        await send.value

        #expect(harness.chat.sentDrafts.count == 1 && viewModel.pending.isEmpty && harness.errorCenter.current == nil)
        #expect(!harness.sleep.held.contains(Self.wait))
    }

    /// A room the caller is out of takes its unsent messages with it, a send waiting to repeat included.
    @Test func leavingTheRoomDuringTheWaitSendsNothingMore() async {
        let waiting = await makeWaitingSend()
        let (harness, viewModel, send) = (waiting.harness, waiting.viewModel, waiting.send)

        harness.controller.removeGroupLocally("g", reason: "left")
        await send.value

        #expect(harness.chat.sentDrafts.count == 1 && viewModel.pending.isEmpty)
        #expect(harness.errorCenter.current == nil && !harness.sleep.held.contains(Self.wait))
    }

    /// The repeat looks before it sends, whoever ended the wait: a bubble that went meanwhile, a room this screen
    /// found closed and another account on the device each leave the first request the only one.
    @Test(arguments: ["the bubble went", "the room closed", "another account"])
    func theRepeatIsNotMadeForASendNobodyWantsAnyMore(change: String) async {
        let waiting = await makeWaitingSend()
        let (harness, viewModel, send) = (waiting.harness, waiting.viewModel, waiting.send)
        switch change {
        case "the bubble went": harness.outbox.replace([], in: "g")
        case "the room closed": viewModel.isGone = true
        default: harness.identity.currentUserID = "u-other"
        }

        endTheWait(of: harness)
        await send.value

        #expect(harness.chat.sentDrafts.count == 1 && harness.errorCenter.current == nil, "\(change)")
        #expect(viewModel.pending.allSatisfy { $0.hasFailed }, "a bubble still there is left failed, to be sent or deleted")
    }
}
