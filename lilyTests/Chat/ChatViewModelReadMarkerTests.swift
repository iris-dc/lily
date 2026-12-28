import Foundation
import Testing
@testable import lily

/// The read marker after a refused flush, and the unread mark the open room moves before any flush reaches the backend.
@MainActor
struct ChatViewModelReadMarkerTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
    private let first = ChatMessage.fixture(id: "m1")
    private let second = ChatMessage.fixture(id: "m2")
    private let interval = Duration.seconds(AppConfig.Chat.readMarkFlushInterval)

    /// A connected controller and a view model for `group`, with Mine holding the group.
    private func makeHarness(cached: [ChatMessage]? = nil) async -> (RealtimeHarness, ChatViewModel) {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: cached.map { .fixture(messages: $0) }, appear: false)
        return (harness, viewModel)
    }

    /// The room opened with its first flush refused, then a live line whose marker is waiting out the interval.
    private func makeRoomWaitingAfterARefusedFlush() async -> (RealtimeHarness, ChatViewModel) {
        let (harness, viewModel) = await makeHarness(cached: [first])
        harness.chat.readMarkerError = AppError.network
        await viewModel.appear()
        harness.chat.readMarkerError = nil
        harness.transport.post(.message(second), to: .room(groupID: "g", epoch: 1))
        await settle(until: { viewModel.room.messages.count == 2 })
        await settle(until: { harness.sleep.held.contains(interval) })
        return (harness, viewModel)
    }

    /// A refused marker is bookkeeping: a warning, no popup, and the next attempt keeps the interval's pace instead
    /// of asking again at once.
    @Test func aFailedReadMarkerFlushWaitsTheIntervalAndStaysQuiet() async {
        let (harness, viewModel) = await makeHarness(cached: [first])
        harness.chat.readMarkerError = AppError.network

        await viewModel.appear()

        #expect(harness.chat.readMarks.map(\.messageID) == ["m1"])
        #expect(harness.errorCenter.current == nil)
        #expect(harness.chatLogs(.warning).contains("Read marker failed for group g: network"))

        harness.chat.readMarkerError = nil
        harness.transport.post(.message(second), to: .room(groupID: "g", epoch: 1))
        await settle(until: { viewModel.room.messages.count == 2 })
        await settle(until: { harness.sleep.held.contains(interval) })
        #expect(harness.chat.readMarks.count == 1, "the refused flush is not repeated at once")
        #expect(harness.sleep.held.filter { $0 == interval }.count == 1, "one attempt waits the interval")

        harness.clock.advance(by: AppConfig.Chat.readMarkFlushInterval)
        harness.sleep.release { $0 == interval }
        await settle(until: { harness.chat.readMarks.map(\.messageID) == ["m1", "m2"] })
    }

    @Test func backgroundingDuringTheWaitAfterAFailureFlushesAtOnce() async {
        let (harness, viewModel) = await makeRoomWaitingAfterARefusedFlush()
        #expect(harness.chat.readMarks.count == 1)

        await viewModel.sceneDidEnterBackground()

        #expect(harness.chat.readMarks.map(\.messageID) == ["m1", "m2"])
        harness.sleep.release { $0 == interval }
        await harness.yield()
        #expect(harness.chat.readMarks.count == 2, "the waiting attempt went with the flush and sends nothing more")
    }

    /// What the open room shows counts as read before the backend hears of it: a Mine snapshot that still reports the
    /// line just read as unread is overruled, while a line newer than anything read here still counts.
    @Test func aLiveMessageReadInTheOpenRoomAdvancesTheUnreadMark() async {
        let (harness, viewModel) = await makeHarness(cached: [first])
        await viewModel.appear()
        harness.transport.post(.message(second), to: .room(groupID: "g", epoch: 1))
        await settle(until: { viewModel.room.messages.count == 2 })
        await settle(until: { harness.sleep.held.contains(interval) })
        #expect(harness.chat.readMarks.map(\.messageID) == ["m1"], "the marker for m2 is still waiting")

        harness.unread.apply(groups: [.fixture(id: "g", lastMessageId: "m2", role: .member, hasUnread: true)])
        #expect(!harness.unread.hasUnread(groupID: "g"))

        harness.unread.apply(groups: [.fixture(id: "g", lastMessageId: "m3", role: .member, hasUnread: true)])
        #expect(harness.unread.hasUnread(groupID: "g"))
    }

    /// The app comes back with the chat still open: the resume protocol reads the room, and the rows it brings are
    /// on screen like a live line, so the dot stays off for them and the backend hears at the marker's pace.
    @Test func rowsACatchUpBroughtIntoTheOpenRoomAreRead() async {
        let (harness, viewModel) = await makeHarness(cached: [first])
        await viewModel.appear()
        harness.chat.newerPages = [.fixture([second])]

        await harness.controller.suspend()
        await harness.controller.resume()

        #expect(viewModel.room.messages.map(\.id) == ["m1", "m2"])
        await settle(until: { harness.sleep.held.contains(interval) })
        harness.unread.apply(groups: [.fixture(id: "g", lastMessageId: "m2", role: .member, hasUnread: true)])
        #expect(!harness.unread.hasUnread(groupID: "g"), "a snapshot taken before the marker moved brings no dot back")

        harness.clock.advance(by: AppConfig.Chat.readMarkFlushInterval)
        harness.sleep.release { $0 == interval }
        await settle(until: { harness.chat.readMarks.map(\.messageID) == ["m1", "m2"] })
        await viewModel.cancel()
    }

    /// The answer lands after Back: the screen's last flush named the row before, and nobody is left to send
    /// another at a pace, so the caller's own message moves the marker at once.
    @Test func anOwnSendThatLandsAfterTheScreenLeftStillMovesTheMarker() async {
        let (harness, viewModel) = await makeHarness(cached: [first])
        await viewModel.appear()
        viewModel.draft.text = "ok, see you"
        harness.chat.holdsRequests = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.chat.sentDrafts.count == 1 })

        await viewModel.cancel()
        harness.chat.releaseRequests()
        await send.value

        #expect(harness.chat.readMarks.map(\.messageID) == ["m1", "sent-1"])
        #expect(!harness.unread.hasUnread(groupID: "g") && !harness.sleep.held.contains(interval))
    }

    /// A backend that moves the marker with the send: no paced flush is armed for the caller's own message, and
    /// leaving the room sends nothing for it.
    @Test func aSendThatMovedTheMarkerIsNeverFlushed() async {
        let (harness, viewModel) = await makeHarness(cached: [first])
        await viewModel.appear()
        harness.chat.sendMovesMarker = true
        viewModel.draft.text = "ok, see you"

        await viewModel.send()
        await drain()
        #expect(!harness.sleep.held.contains(interval), "nothing waits to be told")

        await viewModel.cancel()
        #expect(harness.chat.readMarks.map(\.messageID) == ["m1"] && !harness.unread.hasUnread(groupID: "g"))
    }

    /// The same for an answer that lands after Back: the send's own transaction told the backend.
    @Test func aSendThatMovedTheMarkerAfterTheScreenLeftAsksForNoMarker() async {
        let (harness, viewModel) = await makeHarness(cached: [first])
        await viewModel.appear()
        harness.chat.sendMovesMarker = true
        viewModel.draft.text = "ok, see you"
        harness.chat.holdsRequests = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.chat.sentDrafts.count == 1 })

        await viewModel.cancel()
        harness.chat.releaseRequests()
        await send.value

        #expect(harness.chat.readMarks.map(\.messageID) == ["m1"] && !harness.unread.hasUnread(groupID: "g"))
    }

    /// The same once the app is in the background, where no paced flush will run before it is suspended; back in
    /// front, an own send keeps the marker's pace again.
    @Test func anOwnSendThatLandsInTheBackgroundMovesTheMarkerAtOnce() async {
        let (harness, viewModel) = await makeHarness(cached: [first])
        await viewModel.appear()
        viewModel.draft.text = "ok, see you"
        harness.chat.holdsRequests = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.chat.sentDrafts.count == 1 })

        await viewModel.sceneDidEnterBackground()
        harness.chat.releaseRequests()
        await send.value
        #expect(harness.chat.readMarks.map(\.messageID) == ["m1", "sent-1"])

        viewModel.sceneDidBecomeActive()
        viewModel.draft.text = "on my way"
        await viewModel.send()
        await settle(until: { harness.sleep.held.contains(interval) })
        #expect(harness.chat.readMarks.count == 2, "paced again in front")
        await viewModel.cancel()
    }

    /// A line the caller has not seen arrived after they left: their own message does not mark it read.
    @Test func anOwnSendAfterLeavingKeepsTheMarkerBehindAnUnseenLine() async {
        let (harness, viewModel) = await makeHarness(cached: [first])
        await viewModel.appear()
        viewModel.draft.text = "ok, see you"
        harness.chat.holdsRequests = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.chat.sentDrafts.count == 1 })
        await viewModel.cancel()
        harness.transport.post(.message(second), to: .room(groupID: "g", epoch: 1))
        await settle(until: { harness.unread.hasUnread(groupID: "g") })

        harness.chat.releaseRequests()
        await send.value

        #expect(harness.chat.readMarks.map(\.messageID) == ["m1"] && harness.unread.hasUnread(groupID: "g"))
    }
}
