import Foundation
import Testing
@testable import lily

/// The dot goes the moment a line is read; the backend hears at once on opening and leaving and at the interval's pace
/// in between, and a refusal is bookkeeping, never the popup.
@MainActor
struct ReadMarkerFlusherTests {
    private let interval = AppConfig.Chat.readMarkFlushInterval
    private let chat: FakeChatRepository
    private let unread: UnreadCenter
    private let logger: SpyLogger
    private let clock: DateClock
    private let sleep: HeldSleep
    private let cache: InMemoryChatHistoryCache
    private let flusher: ReadMarkerFlusher

    init() {
        let chat = FakeChatRepository()
        let unread = UnreadCenter()
        let logger = SpyLogger()
        let clock = DateClock()
        let sleep = HeldSleep()
        let cache = InMemoryChatHistoryCache(logger: logger)
        self.chat = chat
        self.unread = unread
        self.logger = logger
        self.clock = clock
        self.sleep = sleep
        self.cache = cache
        flusher = ReadMarkerFlusher(groupID: "g",
                                    repository: chat,
                                    cache: cache,
                                    unread: unread,
                                    logger: logger,
                                    now: { clock.now },
                                    sleep: { try await sleep.sleep(for: $0) })
    }

    @Test func openingFlushesWhatIsShownAndClearsTheDot() async {
        seedRoom(with: "m1")
        unread.markUnread(groupID: "g", messageID: "m1")

        await flusher.opened()

        #expect(chat.readMarks.map(\.groupID) == ["g"] && chat.readMarks.map(\.messageID) == ["m1"])
        #expect(!unread.hasUnread(groupID: "g"))
        #expect(flusher.lastFlushedID == "m1" && flusher.lastFlushAt == clock.now)
        #expect(logger.messages(in: .chat, at: .debug) == ["Read marker flushed for group g"])
    }

    /// A room never cached shows nothing: the dot still goes, the backend has nothing to hear.
    @Test func openingAnEmptyRoomSendsNothing() async {
        unread.markUnread(groupID: "g", messageID: "m1")

        await flusher.opened()

        #expect(chat.readMarks.isEmpty)
        #expect(flusher.lastFlushedID == nil && flusher.lastFlushAt == nil)
        #expect(!unread.hasUnread(groupID: "g"))
    }

    @Test func aReadWithinTheIntervalWaitsAndOneFlushCarriesTheNewestID() async {
        seedRoom(with: "m1")
        await flusher.opened()
        insert("m2")

        flusher.noteRead()
        await settle(until: { sleep.held == [.seconds(interval)] })
        insert("m3")
        flusher.noteRead()

        #expect(sleep.requested == [.seconds(interval)], "the second read joins the waiting flush")
        #expect(chat.readMarks.count == 1)

        clock.advance(by: interval)
        sleep.release { $0 == .seconds(interval) }
        await settle(until: { chat.readMarks.count == 2 })
        #expect(chat.readMarks.last?.messageID == "m3" && sleep.held.isEmpty)
    }

    @Test func aReadAfterTheIntervalFlushesWithoutWaiting() async {
        seedRoom(with: "m1")
        await flusher.opened()
        clock.advance(by: interval)
        insert("m2")

        flusher.noteRead()

        await settle(until: { chat.readMarks.count == 2 })
        #expect(chat.readMarks.last?.messageID == "m2" && sleep.requested.isEmpty)
    }

    @Test func aReadOfWhatWasAlreadyFlushedSchedulesNothing() async {
        seedRoom(with: "m1")
        await flusher.opened()

        flusher.noteRead()
        await drain()

        #expect(sleep.requested.isEmpty && chat.readMarks.count == 1)
    }

    @Test func leavingFlushesAtOnceAndDropsTheWait() async {
        seedRoom(with: "m1")
        await flusher.opened()
        insert("m2")
        flusher.noteRead()
        await settle(until: { sleep.held == [.seconds(interval)] })

        await flusher.flush()

        #expect(chat.readMarks.map(\.messageID) == ["m1", "m2"])
        await settle(until: { sleep.held.isEmpty })
        sleep.release { $0 == .seconds(interval) }
        await drain()
        #expect(chat.readMarks.count == 2, "the waiting attempt went with the flush and sends nothing more")
    }

    /// A refused flush keeps the interval's pace, so a backend that refused is not asked again at once.
    @Test func aFailedFlushKeepsTheIntervalAndTheIDForTheNextAttempt() async {
        seedRoom(with: "m1")
        chat.readMarkerError = AppError.network
        var epochs: [Int] = []
        flusher.onEpoch = { epochs.append($0) }

        await flusher.opened()

        #expect(chat.readMarks.map(\.messageID) == ["m1"])
        #expect(flusher.lastFlushedID == nil && flusher.lastFlushAt == clock.now)
        #expect(logger.messages(in: .chat, at: .warning) == ["Read marker failed for group g: network"])
        #expect(epochs.isEmpty)

        chat.readMarkerError = nil
        flusher.noteRead()
        await settle(until: { sleep.held == [.seconds(interval)] })
        #expect(chat.readMarks.count == 1, "the refused flush is not repeated at once")

        clock.advance(by: interval)
        sleep.release { $0 == .seconds(interval) }
        await settle(until: { chat.readMarks.map(\.messageID) == ["m1", "m1"] })
        #expect(flusher.lastFlushedID == "m1")
    }

    @Test func aNewerEpochInTheAnswerIsHandedOn() async {
        seedRoom(with: "m1")
        chat.responseEpoch = 3
        var epochs: [Int] = []
        flusher.onEpoch = { epochs.append($0) }

        await flusher.opened()

        #expect(epochs == [3])
    }

    /// A row came into the open room that nobody noted (a catch-up brought it): leaving sends it, and the dot a
    /// list read lit for it meanwhile goes with the flush, not with the next list read.
    @Test func leavingClearsTheDotForWhatWasShown() async {
        seedRoom(with: "m1")
        await flusher.opened()
        insert("m2")
        let snapshot = [SportGroup.fixture(id: "g", lastMessageId: "m2", role: .member, hasUnread: true)]
        unread.apply(groups: snapshot)
        #expect(unread.hasUnread(groupID: "g"))

        await flusher.flush()

        #expect(chat.readMarks.map(\.messageID) == ["m1", "m2"] && !unread.hasUnread(groupID: "g"))
        unread.apply(groups: snapshot)
        #expect(!unread.hasUnread(groupID: "g"), "a snapshot older than the flush brings no dot back")
    }

    @Test func anOwnMessageOnScreenKeepsThePace() async {
        seedRoom(with: "m1")
        await flusher.opened()
        insert("m2")

        await flusher.ownMessageStored("m2", onScreen: true)

        await settle(until: { sleep.held == [.seconds(interval)] })
        #expect(chat.readMarks.map(\.messageID) == ["m1"])
    }

    @Test func anOwnMessageStoredAfterTheScreenLeftIsFlushedAtOnce() async {
        seedRoom(with: "m1")
        await flusher.opened()
        insert("m2")

        await flusher.ownMessageStored("m2", onScreen: false)

        #expect(chat.readMarks.map(\.messageID) == ["m1", "m2"] && sleep.requested.isEmpty)
    }

    @Test func anOwnMessageStoredAfterAnUnseenLineLeavesTheMarker() async {
        seedRoom(with: "m1")
        await flusher.opened()
        insert("m2")
        unread.markUnread(groupID: "g", messageID: "m2")
        insert("m3")

        await flusher.ownMessageStored("m3", onScreen: false)

        #expect(chat.readMarks.map(\.messageID) == ["m1"] && unread.hasUnread(groupID: "g"))
        #expect(logger.messages(in: .chat, at: .debug).filter { $0.contains("Read marker kept for group g") }.count == 1)
    }

    /// The backend moved the marker onto the caller's message with the send: nothing is left to tell it.
    @Test func aSendThatMovedTheMarkerLeavesNothingToFlush() async {
        seedRoom(with: "m1")
        await flusher.opened()
        insert("m2")

        flusher.sendMovedMarker(to: "m2")
        await flusher.ownMessageStored("m2", onScreen: false)
        await flusher.flush()
        flusher.noteRead()

        #expect(chat.readMarks.map(\.messageID) == ["m1"] && sleep.requested.isEmpty)
        #expect(flusher.lastFlushedID == "m2")
        #expect(logger.messages(in: .chat, at: .debug).filter { $0.contains("moved with the send of message m2") }.count == 1)
    }

    /// A line that arrived after the caller's message is told as ever, and the marker never steps back.
    @Test func aLineAfterTheSendThatMovedTheMarkerIsStillFlushed() async {
        seedRoom(with: "m1")
        insert("m2")
        insert("m3")
        await flusher.opened()

        flusher.sendMovedMarker(to: "m2")
        #expect(flusher.lastFlushedID == "m3", "the marker only moves forward")
        insert("m4")
        await flusher.flush()

        #expect(chat.readMarks.map(\.messageID) == ["m3", "m4"])
    }

    /// A flush that fails after a send moved the marker past its id gives back its own id, not the send's.
    @Test func aFlushThatFailsAfterASendMovedTheMarkerTakesNothingBack() async {
        seedRoom(with: "m1")
        chat.markerHold.isEnabled = true
        chat.readMarkerError = AppError.network
        let flush = Task { await flusher.flush() }
        await settle(until: { chat.markerHold.isHolding })
        insert("m2")

        flusher.sendMovedMarker(to: "m2")
        chat.markerHold.release()
        await flush.value

        #expect(flusher.lastFlushedID == "m2")
        chat.readMarkerError = nil
        await flusher.flush()
        #expect(chat.readMarks.map(\.messageID) == ["m1"], "the send's message is never sent as a marker")
    }

    private func seedRoom(with id: String) {
        cache.store(.fixture(groupID: "g", messages: [.fixture(id: id, groupID: "g")]), for: "g")
    }

    private func insert(_ id: String) {
        cache.update(groupID: "g") { $0.insert(.fixture(id: id, groupID: "g")) }
    }
}
