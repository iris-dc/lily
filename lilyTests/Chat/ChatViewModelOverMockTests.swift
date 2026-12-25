import Foundation
import Testing
@testable import lily

/// The chat's view model over the mock world's repository and bucket, which answer by the backend's rules: what a
/// failed bubble's Retry and a late Send really walk, not the steps taken by hand.
@MainActor
struct ChatViewModelOverMockTests {
    private let harness = RealtimeHarness()
    private let bucket = MockAttachmentStore()
    private let kickers = MockGroupFixtures.kickersID

    /// The mock world's chat over the suite's bucket, on the harness's clock.
    private func makeRepository() -> MockChatRepository {
        let (logger, identity, clock) = (harness.logger, harness.identity, harness.clock)
        return MockChatRepository(groups: MockGroupRepository(identity: identity, logger: logger),
                                  transport: MockRealtimeTransport(logger: logger),
                                  identity: identity,
                                  logger: logger,
                                  attachments: bucket,
                                  autoReplies: false,
                                  now: { clock.now },
                                  sleep: { _ in })
    }

    /// The view model the harness builds, but over `repository` and with uploads into the suite's bucket.
    private func makeViewModel(for group: SportGroup, over repository: MockChatRepository) -> ChatViewModel {
        let composer = AttachmentComposerModel(groupID: group.id,
                                               caps: .caps(for: group),
                                               repository: repository,
                                               uploader: MockAttachmentUploader(store: bucket) { _ in },
                                               preparer: harness.preparer,
                                               cache: harness.attachmentCache,
                                               errorCenter: harness.errorCenter,
                                               logger: harness.logger)
        return ChatViewModel(group: group,
                             repository: repository,
                             groups: harness.groups,
                             links: SystemRowLinks(events: harness.events,
                                                   tournaments: harness.tournaments,
                                                   eventChanges: harness.eventChanges,
                                                   tournamentChanges: harness.tournamentChanges,
                                                   coachChanges: harness.coachChanges),
                             pasteboard: harness.pasteboard,
                             cache: harness.cache,
                             realtime: harness.controller,
                             catchUp: harness.catchUp,
                             unread: harness.unread,
                             me: harness.me,
                             blocks: harness.blocks,
                             attachments: composer,
                             attachmentLoader: harness.attachmentLoader,
                             identity: harness.identity,
                             errorCenter: harness.errorCenter,
                             outbox: harness.outbox,
                             recorder: harness.recorder,
                             logger: harness.logger,
                             now: { [clock = harness.clock] in clock.now },
                             tryAgainDelay: .zero)
    }

    /// An open chat with a text and one uploaded picture, ready to send.
    private func makeOpenChat() async -> (ChatViewModel, MockChatRepository) {
        let repository = makeRepository()
        let group = SportGroup.fixture(id: kickers, channelEpoch: 1, role: .member)
        harness.groups.result = .success([group])
        await harness.connect()
        let viewModel = makeViewModel(for: group, over: repository)
        await viewModel.appear()
        viewModel.draft.text = "hello"
        viewModel.attachments.add(imageData: Data(repeating: 1, count: 300))
        await settle(until: { viewModel.canSend })
        return (viewModel, repository)
    }

    /// A message composed, left for a day and then sent: the mock's bucket no longer holds its upload, the files go
    /// up again under a new ticket and the message is stored once, under its own client id.
    @Test func aMessageSentADayAfterItsUploadGoesUpAgainAndIsStoredOnce() async throws {
        let (viewModel, repository) = await makeOpenChat()
        let clientID = viewModel.draft.clientMessageID
        let first = try #require(viewModel.attachments.drafts.first?.uploadedRef).attachmentId
        harness.clock.advance(by: AppConfig.Chat.Attachments.mockUploadRetention)

        await viewModel.send()

        #expect(viewModel.pending.isEmpty && harness.errorCenter.current == nil)
        let stored = try await repository.newest(groupID: kickers).items.filter { $0.clientMessageId == clientID }
        let attachmentID = try #require(stored.first?.attachments.first).id
        #expect(stored.count == 1 && attachmentID != first, "one message, under the new upload")
        #expect(bucket.data(for: attachmentID, variant: .full) == Data(repeating: 1, count: 300))
        #expect(harness.logger.messages(in: .chat, at: .warning).count { $0.contains("names uploads that are gone") } == 1)
    }

    /// The upload is held by an earlier request of the send for the claim's whole life: the mock answers as the
    /// backend does, the bubble fails with Retry under the true sentence, and once the claim lapsed the same
    /// upload is sent, with no new ticket.
    @Test func aSendWhoseUploadIsHeldFailsWithRetryAndGoesOnceTheClaimLapsed() async throws {
        let (viewModel, repository) = await makeOpenChat()
        let clientID = viewModel.draft.clientMessageID
        let uploaded = try #require(viewModel.attachments.drafts.first?.uploadedRef).attachmentId
        bucket.claim(uploaded, now: harness.clock.now)

        await viewModel.send()

        let bubble = try #require(viewModel.pending.first)
        #expect(bubble.hasFailed && bubble.canRetry && !bubble.needsUpload)
        #expect(harness.errorCenter.current?.error == .tryAgainLater(retryAfter: AppConfig.Chat.Attachments.mockClaimLife))

        harness.clock.advance(by: AppConfig.Chat.Attachments.mockClaimLife)
        await viewModel.retry(bubble)

        #expect(viewModel.pending.isEmpty)
        let stored = try await repository.newest(groupID: kickers).items.filter { $0.clientMessageId == clientID }
        #expect(stored.count == 1 && stored.first?.attachments.map(\.id) == [uploaded], "the same upload")
    }
}
