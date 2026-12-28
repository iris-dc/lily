import Foundation
import Testing
@testable import lily

/// The chat and realtime wiring per launch argument; the main suite is at its type-body limit. The mock echo runs on
/// the real clock, so the end-to-end case waits for it on a probe; the time limit keeps a lost echo from hanging.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct AppDependenciesChatTests {
    @Test func mockEventsSelectTheInMemoryChatAndBusAndTheDefaultTheRemoteOnes() async {
        let mocked = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents], defaults: makeTestDefaults())
        #expect(mocked.chatRepository is MockChatRepository)
        #expect((mocked.chatRepository as? MockChatRepository)?.autoReplies == false)
        #expect(mocked.realtime.transport is MockRealtimeTransport)
        #expect(mocked.realtime.endpointProvider is FixedRealtimeEndpointProvider)
        #expect(await mocked.realtime.endpointProvider.endpoint() == AppConfig.Realtime.mockEndpoint)

        let remote = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())
        #expect(remote.chatRepository is RemoteChatRepository)
        let transport = remote.realtime.transport as? AppSyncRealtimeTransport
        #expect(transport?.socket is URLSessionEventsSocket)
        #expect(transport?.tokenProvider is CognitoAuthService, "the socket reads the same tokens as the API client")
        #expect(remote.realtime.endpointProvider is RemoteRealtimeEndpointProvider)
        #expect(await remote.realtime.endpointProvider.endpoint() == nil, "no endpoint until /api/me or the argument names one")
    }

    @Test func realtimeEndpointLaunchArgumentOverridesDiscovery() async {
        let arguments = [AppConfig.LaunchArguments.realtimeEndpoint, "https://abc.appsync-realtime-api.eu-central-1.amazonaws.com/event"]
        let dependencies = AppDependencies.makeDefault(arguments: arguments, defaults: makeTestDefaults())

        #expect(await dependencies.realtime.endpointProvider.endpoint() == URL(string: arguments[1]))

        let logger = SpyLogger()
        #expect(AppDependencies.realtimeEndpoint(from: [arguments[0], "not a url"], logger: logger) == nil)
        #expect(logger.messages(in: .network, at: .warning).count == 1)
        #expect(!logger.entries.contains { $0.message.contains("not a url") }, "the value is not logged")
    }

    @Test func mockChatRepliesLaunchArgumentTurnsOnTheAutoReply() {
        let arguments = [AppConfig.LaunchArguments.mockEvents, AppConfig.LaunchArguments.mockChatReplies]
        let dependencies = AppDependencies.makeDefault(arguments: arguments, defaults: makeTestDefaults())
        #expect((dependencies.chatRepository as? MockChatRepository)?.autoReplies == true)
    }

    /// The attachment collaborators follow the data layer: the mock store's uploader with mock events, the real
    /// preparer unless the mock picker is asked for, the bucket uploader and the disk cache otherwise.
    @Test func attachmentCollaboratorsFollowTheLaunchArguments() {
        let mocked = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents], defaults: makeTestDefaults())
        #expect(mocked.groups.attachments.uploader is MockAttachmentUploader)
        #expect(mocked.groups.attachments.preparer is DeviceMediaPreparer)

        let picker = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents,
                                                             AppConfig.LaunchArguments.mockAttachmentPicker],
                                                 defaults: makeTestDefaults())
        #expect(picker.groups.attachments.preparer is MockMediaPreparer)
        #expect(picker.makeAttachmentComposer(for: SportGroup.fixture(id: "g")).picksWithoutPicker)

        let remote = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())
        #expect(remote.groups.attachments.uploader is URLSessionAttachmentUploader)
        #expect(remote.groups.attachments.preparer is DeviceMediaPreparer)
        #expect(!remote.makeAttachmentComposer(for: SportGroup.fixture(id: "g")).picksWithoutPicker)
        #expect(remote.groups.sessionObservers.contains { $0 === remote.groups.attachments.cache })
    }

    /// `notifySessionWillEnd` awaits observers in registration order, so the loader's drain precedes the cache's sweep.
    @Test func theLoaderEndsItsDownloadsBeforeTheCacheSweeps() throws {
        let dependencies = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())
        let observers = dependencies.groups.sessionObservers

        let loader = try #require(observers.firstIndex { $0 === dependencies.groups.attachments.loader })
        let cache = try #require(observers.firstIndex { $0 === dependencies.groups.attachments.cache })
        #expect(loader < cache)
    }

    @Test func chatCollaboratorsAreSharedInstances() {
        let dependencies = makePreviewDependencies()
        #expect(dependencies.realtime === dependencies.groups.realtime)
        #expect(dependencies.chatHistory === dependencies.groups.chatHistory)
        #expect(dependencies.unreadCenter === dependencies.groups.unreadCenter)
        #expect(dependencies.realtime.cache === dependencies.chatHistory)
        #expect(dependencies.realtime.store === dependencies.myGroups)
        #expect(dependencies.outbox === dependencies.groups.outbox)
        let viewModel = dependencies.makeChatViewModel(for: SportGroup.fixture(id: "g"))
        #expect(viewModel.outbox === dependencies.outbox)
        #expect(viewModel.blocks === dependencies.groups.blocks)
    }

    /// One store feeds every room's rows and the shell's sync; sign-out empties it with the rest of the account.
    @Test func theBlockListIsOneStoreThatSignOutClears() async throws {
        let dependencies = makeMockDependencies()
        #expect(dependencies.blocks === dependencies.groups.blocks)
        #expect(dependencies.groups.sessionObservers.contains { $0 === dependencies.groups.blocks })
        await dependencies.sessionController.signIn(with: .apple)
        try await dependencies.blocks.block(userID: "u-9")
        #expect(dependencies.blocks.blockedUserIDs == ["u-9"])

        await dependencies.sessionController.signOut()

        #expect(dependencies.blocks.blockedUserIDs.isEmpty)
    }

    @Test func chatStateClearsOnSignOut() async {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.realtime.setDesired(active: true, user: dependencies.sessionController.state.user)
        dependencies.chatHistory.store(ChatRoomState(groupID: "g", channelEpoch: 1), for: "g")
        dependencies.unreadCenter.markUnread(groupID: "g", messageID: "m1")
        dependencies.outbox.replace([PendingMessage(draft: MessageDraft(), sentAt: .now)], in: "g")
        #expect(dependencies.realtime.state == .connected)

        await dependencies.sessionController.signOut()
        await settle(until: { dependencies.realtime.state == .disconnected })

        #expect(dependencies.chatHistory.cachedGroupIDs.isEmpty && dependencies.unreadCenter.unreadGroupIDs.isEmpty)
        #expect(dependencies.outbox.messages(in: "g").isEmpty, "the unsent bubbles go with the account")
        #expect(dependencies.realtime.subscribedRooms.isEmpty)
    }

    /// The root hands a room the caller is out of to the outbox: the room's unsent bubbles go with it, and no
    /// other room's do. The harness of the chat suites wires its own copy of this line.
    @Test func aRemovedRoomTakesItsUnsentBubblesAndNoOtherRooms() {
        let dependencies = makeMockDependencies()
        dependencies.outbox.replace([PendingMessage(draft: MessageDraft(), sentAt: .now)], in: "g")
        dependencies.outbox.replace([PendingMessage(draft: MessageDraft(), sentAt: .now)], in: "other")

        dependencies.realtime.removeGroupLocally("g", reason: "the caller is out of the room")

        #expect(dependencies.outbox.messages(in: "g").isEmpty, "the root wires the removal to the outbox")
        #expect(dependencies.outbox.messages(in: "other").count == 1, "another room keeps its own")
    }

    /// The mock run end to end: Mine feeds the rooms and the unread set, a chat opens on fixtures and reads its room
    /// for good (the next Mine load shows it read), a send echoes back.
    @Test func theMockChatWorksThroughTheFactories() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.realtime.setDesired(active: true, user: dependencies.sessionController.state.user)
        dependencies.myGroupsDidLoad()
        dependencies.myGroupsDidChange()
        #expect(dependencies.unreadCenter.unreadGroupIDs == [MockGroupFixtures.kickersID, MockGroupFixtures.martaConversationID])
        #expect(dependencies.realtime.subscribedRooms.count == AppConfig.Realtime.maxRoomSubscriptions,
                "twelve rooms want a slot (groups, the conversation, tournament and event rooms, past included); the cap decides")

        let kickers = try #require(dependencies.myGroups.groups.first { $0.id == MockGroupFixtures.kickersID })
        let viewModel = dependencies.makeChatViewModel(for: kickers)
        await viewModel.appear()
        #expect(viewModel.rows.count > AppConfig.Chat.mockMessagesPerRoom)
        #expect(dependencies.unreadCenter.unreadGroupIDs == [MockGroupFixtures.martaConversationID],
                "the conversation is still unread")

        await dependencies.myGroups.reload()
        dependencies.myGroupsDidLoad()
        #expect(dependencies.unreadCenter.unreadGroupIDs == [MockGroupFixtures.martaConversationID],
                "a load after reading the room brings no dot back")
        #expect(dependencies.myGroups.groups.first { $0.id == MockGroupFixtures.kickersID }?.hasUnread == false)

        // The controller applies an envelope to the room cache before it hands it to its consumers, so once the probe
        // has the echo, the cache has already seen it.
        let echoes = dependencies.realtime.news(for: kickers.id)
        let echo = Task { await echoes.compactMap(\.event).first { _ in true } }
        viewModel.draft.text = "hello"
        await viewModel.send()
        #expect(viewModel.pending.isEmpty && viewModel.room.messages.last?.text == "hello")
        let sent = try #require(viewModel.room.messages.last)
        #expect(await echo.value == .message(sent), "the send echoes back over the mock bus")
        #expect(viewModel.room.messages.filter { $0.text == "hello" }.count == 1, "the echo is deduplicated")
        await viewModel.cancel()
    }
}
