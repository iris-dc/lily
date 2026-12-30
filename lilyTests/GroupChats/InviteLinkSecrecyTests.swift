import Foundation
import Testing
@testable import lily

/// The invite token is a secret: whoever holds it may join. Whatever the repositories and the view models do with a
/// link, it leaves the device in a request body alone and reaches no log line.
@MainActor
struct InviteLinkSecrecyTests {
    private let logger = SpyLogger()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let token = GroupChatInviteLink.fixtureToken

    /// What a backend may answer a link route with, the token inside: refusals, a fault, and bodies that do not decode.
    nonisolated private static let unhappyAnswers: [StubURLProtocol.Response] = {
        let token = GroupChatInviteLink.fixtureToken
        let link = #"https://iskra.red/join#\#(token)"#
        return [
            .init(status: 404, json: #"{"code":"INVITE_LINK_NOT_FOUND","message":"No link \#(token)"}"#),
            .init(status: 409, json: #"{"code":"GROUP_FULL","message":"\#(link) is full"}"#),
            .init(status: 409, json: #"{"code":"TRY_AGAIN","message":"\#(token)"}"#),
            .init(status: 400, json: #"{"code":"VALIDATION_FAILED","message":"token \#(token) is malformed"}"#),
            .init(status: 500, json: link),
            .init(status: 200, json: #"{"url":"\#(link)"#),
            .init(status: 200, json: #"{"url":["\#(link)"]}"#),
            .init(status: 200, json: #"{"link":"\#(link)","chatId":"\#(token)"}"#),
            .init(status: 200, json: #"{"url":7,"chatId":7,"name":"\#(token)"}"#),
        ]
    }()

    /// Every line logged so far that carries one of `secrets`.
    private func leaks(of secrets: [String]) -> [String] {
        logger.entries.map(\.message).filter { line in secrets.contains { line.contains($0) } }
    }

    private func remote(_ backend: StubBackend) -> RemoteGroupChatRepository {
        let client = URLSessionAPIClient(session: backend.makeSession(),
                                         baseURL: backend.baseURL,
                                         identity: identity,
                                         logger: logger)
        return RemoteGroupChatRepository(client: client)
    }

    private func makeJoinViewModel(_ repository: any GroupChatRepository, token: String) -> JoinGroupChatViewModel {
        let errorCenter = ErrorCenter(logger: logger)
        let store = MyGroupsStore(repository: FakeGroupRepository(),
                                  identity: identity,
                                  changes: ChangeTracker(),
                                  errorCenter: errorCenter,
                                  logger: logger)
        return JoinGroupChatViewModel(link: .fixture(token: token),
                                      repository: repository,
                                      identity: identity,
                                      store: store,
                                      errorCenter: errorCenter,
                                      logger: logger,
                                      tryAgainDelay: .zero,
                                      onJoined: { _ in })
    }

    private func makeLinkViewModel(_ repository: any GroupChatRepository, chat: SportGroup) -> GroupChatInviteLinkViewModel {
        GroupChatInviteLinkViewModel(chat: chat,
                                     repository: repository,
                                     links: InviteLinkMemory(),
                                     pasteboard: SpyPasteboard(),
                                     errorCenter: ErrorCenter(logger: logger),
                                     logger: logger,
                                     tryAgainDelay: .zero,
                                     sleep: { _ in })
    }

    /// The answers carry the link and the bodies the token; the URL, the headers and the log carry neither.
    @Test func theRemoteRoutesSendTheTokenInTheBodyAloneAndLogNoneOfIt() async throws {
        let backend = StubBackend { request in
            let path = request.url?.path() ?? ""
            let json = path.hasSuffix("/preview") ? ContractSamples.groupChatInvitePreview
                : path.hasSuffix("/join") ? ContractSamples.groupChatJoined : ContractSamples.groupChatInviteLink
            return .success(StubURLProtocol.Response(status: 200, json: json))
        }
        let repository = remote(backend)

        let link = try await repository.inviteLink(chatID: "c")
        let reset = try await repository.resetInviteLink(chatID: "c")
        _ = try await repository.previewInvite(token: token)
        _ = try await repository.join(token: token)

        #expect(link.fragment == token && reset.fragment == token, "the sample's link is the secret under test")
        #expect(leaks(of: [token]).isEmpty && logger.entries.count >= 4, "\(leaks(of: [token]))")
        #expect(backend.requests.count == 4)
        for request in backend.requests {
            #expect(request.url?.absoluteString.contains(token) == false, "never in a path or a query")
            #expect(request.allHTTPHeaderFields?.values.contains { $0.contains(token) } != true)
        }
        let bodies = backend.requests.suffix(2).compactMap { $0.httpBody.flatMap { String(data: $0, encoding: .utf8) } }
        #expect(bodies == [#"{"token":"\#(token)"}"#, #"{"token":"\#(token)"}"#])
    }

    /// A refusal's message, a fault's body and an answer that does not decode never reach the log, and no error
    /// thrown names the token.
    @Test(arguments: unhappyAnswers)
    func aRefusedOrGarbledAnswerLogsNoneOfTheToken(answer: StubURLProtocol.Response) async {
        let repository = remote(StubBackend { _ in .success(answer) })
        var thrown: [any Error] = []
        let calls: [() async throws -> Void] = [
            { _ = try await repository.inviteLink(chatID: "c") },
            { _ = try await repository.resetInviteLink(chatID: "c") },
            { _ = try await repository.previewInvite(token: token) },
            { _ = try await repository.join(token: token) },
        ]

        for call in calls {
            do { try await call() } catch { thrown.append(error) }
        }

        #expect(thrown.count == 4 && thrown.allSatisfy { !"\($0)".contains(token) && !$0.localizedDescription.contains(token) })
        #expect(leaks(of: [token]).isEmpty && logger.entries.count >= 4, "\(leaks(of: [token]))")
    }

    /// The join sheet over the mock, through every state it has: a join, a dead link, a chat without room.
    @Test func theJoinSheetLogsChatIdsAndNeverTheToken() async {
        let groups = MockGroupRepository(identity: identity, logger: logger)
        let mock = MockGroupChatRepository(groups: groups, identity: identity, logger: logger)
        let tokens = [MockGroupChatFixtures.morningRunnersToken, MockGroupChatFixtures.cityLeagueToken, token]

        for token in tokens {
            let viewModel = makeJoinViewModel(mock, token: token)
            await viewModel.load()
            await viewModel.join()
        }

        #expect(leaks(of: tokens).isEmpty, "\(leaks(of: tokens))")
        #expect(logger.hasLine(in: .groups, at: .info, mentioning: MockGroupChatFixtures.morningRunnersID, "invite link"))
        #expect(logger.hasLine(in: .groups, at: .warning, mentioning: "no longer works"))
    }

    /// The join sheet's failures, each with its read-back or its popup.
    @Test(arguments: [AppError.network, .inviteLinkUnavailable, .groupChatFull, .inviteLinkNotFound, .tryAgain, .sessionExpired])
    func aFailedPreviewOrJoinLogsNoneOfTheToken(error: AppError) async {
        let fake = FakeGroupChatRepository()
        fake.previewResults = [.failure(error)]
        let unread = makeJoinViewModel(fake, token: token)
        await unread.load()

        fake.previewResults = [.success(.fixture())]
        fake.joinResult = .failure(error)
        let refused = makeJoinViewModel(fake, token: token)
        await refused.load()
        await refused.join()

        #expect(fake.joinedTokens.first == token && leaks(of: [token]).isEmpty, "\(leaks(of: [token]))")
        #expect(logger.entries.contains { $0.level == .warning || $0.level == .error }, "the failure itself is logged")
    }

    /// The link sheet over the mock: reading, copying and resetting name the chat and never the link.
    @Test func theLinkSheetLogsTheChatAndNeverItsLink() async throws {
        let groups = MockGroupRepository(identity: identity, logger: logger)
        let mock = MockGroupChatRepository(groups: groups, identity: identity, logger: logger)
        let people = [MockGroupFixtures.memberID(for: "Marta"), MockGroupFixtures.memberID(for: "Jonas")]
        let chat = try await mock.create(GroupChatDraft(name: "Sunday five", memberIDs: people))
        let viewModel = makeLinkViewModel(mock, chat: chat)

        await viewModel.load()
        let first = try #require(viewModel.link)
        await viewModel.copy()
        await viewModel.reset()
        let second = try #require(viewModel.link)

        let secrets = [first, second].flatMap { [$0.absoluteString] + [$0.fragment].compactMap { $0 } } + ["join#"]
        #expect(first != second && leaks(of: secrets).isEmpty, "\(leaks(of: secrets))")
        #expect(logger.count(in: .groups, mentioning: "Invite link of group chat \(chat.id)") == 3)
    }

    /// The link sheet's failures over the fake, whose links end in a name the log must not show either.
    @Test(arguments: [AppError.network, .inviteLinkUnavailable, .tryAgain, .groupNotFound])
    func aFailedReadOrResetLogsNoneOfTheLink(error: AppError) async {
        let fake = FakeGroupChatRepository()
        fake.resetResult = .failure(error)
        let viewModel = makeLinkViewModel(fake, chat: .groupChatFixture(id: "c", role: .owner))
        await viewModel.load()
        await viewModel.reset()
        fake.linkResults = [.failure(error)]
        await makeLinkViewModel(fake, chat: .groupChatFixture(id: "c", role: .owner)).load()

        let secrets = ["join#", "#first", "#second", "iskra.red"]
        #expect(leaks(of: secrets).isEmpty, "\(leaks(of: secrets))")
        #expect(logger.entries.contains { $0.level == .error && $0.message.contains("group chat c") })
    }
}
