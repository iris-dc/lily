import Foundation
import Testing
@testable import lily

@MainActor
struct RemoteInteractionRecorderTests {
    private let client = FakeAPIClient()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let sleep = HeldSleep()
    private let flushDelay: Duration = .seconds(30)

    /// `nonisolated`: read by the stored property initialisers below.
    nonisolated private static let date = Date(timeIntervalSince1970: 1_800_000_000)
    private let viewed = Interaction.viewed(.fixture(id: "evt", hostUserId: "host"), at: Self.date)
    private let switched = Interaction.presentationChanged(.map, at: Self.date)

    private func makeRecorder(batchSize: Int = 3, maxBuffered: Int = 5) -> RemoteInteractionRecorder {
        RemoteInteractionRecorder(client: client,
                                  identity: identity,
                                  logger: logger,
                                  batchSize: batchSize,
                                  flushDelay: flushDelay,
                                  maxBuffered: maxBuffered) { [sleep] in try await sleep.sleep(for: $0) }
    }

    private var sentBatches: [InteractionBatch] { client.requests.compactMap { $0.body as? InteractionBatch } }

    @Test func guestsAreNeverRecorded() async {
        identity.currentUserID = nil
        let recorder = makeRecorder()

        recorder.record(viewed)
        await recorder.flush()

        #expect(client.requests.isEmpty)
        #expect(sleep.requested.isEmpty, "no timer is armed for nothing")
        #expect(logger.messages(in: .statistics, at: .debug).contains { $0.contains("Guest event_viewed") })
    }

    @Test func flushPostsOneBatchToTheInteractionsPath() async throws {
        client.responses = [InteractionReceipt(accepted: 2)]
        let recorder = makeRecorder()

        recorder.record(viewed)
        recorder.record(switched)
        await recorder.flush()

        let request = try #require(client.requests.first)
        #expect(request.method == .post)
        #expect(request.path == "/api/interactions")
        #expect(request.queryItems.isEmpty)
        #expect(sentBatches == [InteractionBatch(interactions: [viewed, switched])])
        #expect(logger.messages(in: .statistics, at: .info).contains { $0.contains("Sent 2") && $0.contains("accepted 2") })
    }

    @Test func reachingTheBatchSizeSendsWithoutWaiting() async {
        client.responses = [InteractionReceipt(accepted: 3)]
        let recorder = makeRecorder(batchSize: 3)

        for _ in 0..<3 { recorder.record(viewed) }
        await settle(until: { client.requests.count == 1 })

        #expect(sentBatches.first?.interactions.count == 3)
        await drain()
        #expect(client.requests.count == 1, "the timer armed by the first record must not send again")
    }

    @Test func aSmallBatchIsSentAfterTheDelayByOneTimer() async {
        client.responses = [InteractionReceipt(accepted: 2)]
        let recorder = makeRecorder()

        recorder.record(viewed)
        recorder.record(switched)
        await settle(until: { sleep.requested.count == 1 })
        #expect(sleep.requested == [flushDelay])
        #expect(client.requests.isEmpty)

        sleep.release()
        await settle(until: { client.requests.count == 1 })
        #expect(sentBatches == [InteractionBatch(interactions: [viewed, switched])])
    }

    /// The cancel is seen where it shows: the held sleep lets a cancelled sleeper go. One left waiting would
    /// later clear a newer timer's slot and flush early.
    @Test func anExplicitFlushCancelsThePendingTimer() async {
        client.responses = [InteractionReceipt(accepted: 1)]
        let recorder = makeRecorder()
        recorder.record(viewed)
        await settle(until: { sleep.held.count == 1 })

        await recorder.flush()
        await settle(until: { sleep.held.isEmpty })

        #expect(client.requests.count == 1)
        #expect(sentBatches.first?.interactions == [viewed])

        recorder.record(switched)
        await settle(until: { sleep.requested.count == 2 })
        #expect(sleep.held.count == 1, "the next interaction arms one timer, beside none left over")
    }

    @Test func entriesOfAnotherUserAreDropped() async {
        client.responses = [InteractionReceipt(accepted: 1)]
        let recorder = makeRecorder()
        recorder.record(viewed)

        identity.currentUserID = "someone-else"
        recorder.record(switched)
        await recorder.flush()

        #expect(sentBatches == [InteractionBatch(interactions: [switched])])
        #expect(logger.messages(in: .statistics, at: .debug).contains { $0.contains("Dropped 1") })
    }

    @Test func signingOutBeforeTheFlushDropsEverything() async {
        let recorder = makeRecorder()
        recorder.record(viewed)

        identity.currentUserID = nil
        await recorder.flush()

        #expect(client.requests.isEmpty)
    }

    /// Statistics are never worth a popup or a retry: the batch is lost, and the log says so.
    @Test func aFailedSendIsLoggedNeverThrownAndNotRetried() async {
        client.error = APIError.http(status: 500, body: nil)
        let recorder = makeRecorder()
        recorder.record(viewed)

        await recorder.flush()
        client.error = nil
        await recorder.flush()

        #expect(client.requests.count == 1)
        #expect(logger.messages(in: .statistics, at: .warning).contains { $0.contains("Sending 1 interactions failed") })
    }

    @Test func theBufferKeepsOnlyTheNewestBeyondItsCap() async {
        client.responses = [InteractionReceipt(accepted: 2)]
        let recorder = makeRecorder(batchSize: 100, maxBuffered: 2)
        let dates = (0..<3).map { Date(timeIntervalSince1970: TimeInterval($0)) }

        for date in dates { recorder.record(.presentationChanged(.list, at: date)) }
        await recorder.flush()

        #expect(sentBatches.first?.interactions.map(\.occurredAt) == Array(dates[1...]))
        #expect(logger.messages(in: .statistics, at: .debug).contains { $0.contains("Buffer full") })
    }

    /// Laurel refuses a body of more than `statistics.max-batch-size` (50) interactions whole: the buffer, which a
    /// flush posts as one body, never holds more.
    @Test func aFlushNeverPostsMoreThanTheBackendTakes() async {
        #expect(AppConfig.Statistics.maxBuffered == 50)
        client.responses = [InteractionReceipt(accepted: 50)]
        let recorder = makeRecorder(batchSize: 1_000, maxBuffered: AppConfig.Statistics.maxBuffered)

        for _ in 0..<60 { recorder.record(switched) }
        await recorder.flush()

        #expect(sentBatches.count == 1 && sentBatches.first?.interactions.count == 50)
    }

    /// The timer task holds the recorder weakly: a recorder let go mid-delay is freed, not kept for the sleep.
    @Test func aSleepingTimerDoesNotKeepTheRecorderAlive() async {
        weak var released: RemoteInteractionRecorder?
        do {
            let recorder = makeRecorder()
            released = recorder
            recorder.record(viewed)
            await settle(until: { sleep.requested.count == 1 })
        }

        #expect(released == nil)
        sleep.release()
        await drain()
        #expect(client.requests.isEmpty, "the freed recorder sends nothing when its timer wakes")
    }

    @Test func anEmptyFlushSendsNothing() async {
        let recorder = makeRecorder()

        await recorder.flush()
        await recorder.sessionWillEnd()

        #expect(client.requests.isEmpty)
        #expect(sleep.requested.isEmpty, "no deadline is armed for nothing")
    }

    /// The Bearer still goes out before the session ends, so the user's last interactions reach the backend.
    @Test func bufferedInteractionsAreFlushedBeforeSignOut() async {
        client.responses = [InteractionReceipt(accepted: 2)]
        let recorder = makeRecorder(batchSize: 3)
        recorder.record(viewed)
        recorder.record(switched)

        await recorder.sessionWillEnd()

        #expect(sentBatches.map(\.interactions) == [[viewed, switched]])
        identity.currentUserID = nil
        recorder.sessionDidEnd()
        await recorder.flush()
        #expect(client.requests.count == 1, "nothing is left to send after the session ended")
        await settle(until: { sleep.held.isEmpty })
    }

    /// A stalled network never holds the sign-out: the deadline wins, the parked send is cancelled and never retried.
    @Test func aSlowFlushDoesNotHoldTheSignOut() async {
        client.holdsRequests = true
        let recorder = makeRecorder()
        recorder.record(viewed)
        recorder.record(switched)

        let ending = Task { await recorder.sessionWillEnd() }
        await settle(until: { sleep.held.contains(AppConfig.Statistics.signOutFlushTimeout) })
        sleep.release(where: { $0 == AppConfig.Statistics.signOutFlushTimeout })
        await ending.value

        #expect(logger.messages(in: .statistics, at: .warning).contains { $0.contains("gave up") })
        client.releaseRequests()
        await settle(until: { logger.messages(in: .statistics, at: .warning).count == 2 })
        #expect(logger.messages(in: .statistics, at: .warning).contains { $0.contains("Sending 2 interactions failed") })
        #expect(client.requests.count == 1, "the cancelled send is not retried")
    }

    /// The account-deleted end (the deletion contract): nothing goes out on the dead account's behalf; what is
    /// buffered falls to `sessionDidEnd()`'s drop.
    @Test func theAccountDeletedEndSendsNothing() async {
        let recorder = makeRecorder()
        recorder.record(viewed)

        await recorder.sessionWillEndWithoutNetwork()

        #expect(client.requests.isEmpty)
        recorder.sessionDidEnd()
        await settle(until: { sleep.held.isEmpty })
    }

    /// Once the session has ended the Bearer is gone, so what is still buffered is dropped and its timer stopped.
    @Test func signOutDropsWhatIsStillBufferedAndStopsTheTimer() async {
        let recorder = makeRecorder()
        recorder.record(viewed)
        recorder.record(switched)
        await settle(until: { sleep.held == [flushDelay] })

        recorder.sessionDidEnd()
        await recorder.flush()

        #expect(client.requests.isEmpty, "the identity still names the user, so only the drop keeps the flush quiet")
        await settle(until: { sleep.held.isEmpty })
        #expect(logger.messages(in: .statistics, at: .debug).contains { $0.contains("Dropped 2") })
    }

    /// A record made while a batch is in flight is neither lost nor sent twice: it waits for the next batch.
    @Test func aRecordDuringASendIsKeptForTheNextBatch() async {
        client.responses = [InteractionReceipt(accepted: 3), InteractionReceipt(accepted: 1)]
        client.holdsRequests = true
        let recorder = makeRecorder(batchSize: 3)
        let third = Interaction.viewed(.fixture(id: "evt-2", hostUserId: "host"), at: Self.date)
        for interaction in [viewed, switched, third] { recorder.record(interaction) }
        await settle(until: { client.requests.count == 1 })

        let late = Interaction.viewed(.fixture(id: "evt-3", hostUserId: "host"), at: Self.date)
        recorder.record(late)
        client.releaseRequests()
        await settle(until: { logger.messages(in: .statistics, at: .info).contains { $0.contains("Sent 3") } })
        await recorder.flush()

        #expect(sentBatches.map(\.interactions) == [[viewed, switched, third], [late]])
    }
}
