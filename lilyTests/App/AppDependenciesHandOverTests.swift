import Foundation
import Testing
@testable import lily

/// One account leaves and another comes on the same device, over the mock composition root and the app's own
/// session observers: whatever the timing, the first account's session ends for every observer before the
/// second begins, so nothing the first opened is there for the second. Which stores are filled and read is in
/// `+Stores`.
@MainActor
struct AppDependenciesHandOverTests {
    /// Where this test's root keeps its list snapshots.
    let snapshotFolder = FileManager.default.temporaryDirectory.appending(path: "hand-over-\(UUID().uuidString)")

    /// The observers ahead of `slow` have had their last word. The disk cache sweeps on a queue of its own, so
    /// this waits on the clock, not on main-actor yields. Both roots here sign in without a pause, so a
    /// sign-in that were let through would land within the yields that follow.
    private func lastWordsSaid(before slow: SpySessionObserver) async throws {
        let deadline = ContinuousClock.now + .seconds(10)
        while slow.willEndCount == 0, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(2)) }
        #expect(slow.willEndCount == 1)
    }

    /// What an account left behind, for looking after the next one signed in.
    struct Traces {
        let room: String
        let chat: String
        let booking: String
        let shellGeneration: Int
    }

    /// Whoever is signed in opens a room, so the chat cache holds it; one of its messages is marked unread, a
    /// bubble of theirs waits unsent, the shell's lists and Mine hold their answers, the session holds an
    /// invite link, and every other store holds its own (`fillStores`). A push kind is muted, which is the
    /// device's.
    func leaveTraces(in dependencies: AppDependencies) async throws -> Traces {
        let room = MockGroupFixtures.kickersID
        let chat = MockGroupChatFixtures.fridayPadelID
        let generation = dependencies.navigation.shellGeneration
        let page = try await dependencies.chatRepository.newest(groupID: room)
        var opened = ChatRoomState(groupID: room, channelEpoch: page.channelEpoch)
        opened.applyNewest(page)
        dependencies.chatHistory.store(opened, for: room)
        dependencies.unreadCenter.markUnread(groupID: room, messageID: try #require(page.items.last).id)
        dependencies.outbox.replace([PendingMessage(draft: MessageDraft(clientMessageID: "c-unsent"), sentAt: .now)], in: room)
        await dependencies.lists.exploreEvents.load()
        await dependencies.lists.homeEvents.load()
        await dependencies.myGroups.reload()
        let link = try #require(GroupChatInviteLink.url(carrying: MockGroupChatFixtures.fridayPadelToken))
        dependencies.groups.heldInviteLinks.keep(link, of: chat)
        dependencies.notificationPreferences.set(.eventReminder, enabled: false)
        let booking = try await fillStores(of: dependencies)
        let traces = Traces(room: room, chat: chat, booking: booking, shellGeneration: generation)
        let empty = stores(of: traces, in: dependencies).filter { !$0.holds }.map(\.name)
        #expect(empty.isEmpty, "every store holds something of the first account, but: \(empty)")
        return traces
    }

    /// None of it is there any more, in any store, and the shell was built anew once.
    func expectNothingLeft(of traces: Traces,
                           in dependencies: AppDependencies,
                           sourceLocation: SourceLocation = #_sourceLocation) {
        let left = leftovers(of: traces, in: dependencies)
        #expect(left.isEmpty, "nothing of the first account is there for the second: \(left)", sourceLocation: sourceLocation)
        let generation = dependencies.navigation.shellGeneration
        #expect(generation == traces.shellGeneration + 1, "the shell is built anew", sourceLocation: sourceLocation)
    }

    /// The landing is up while a sign-out has its last word (a device being unregistered on a slow connection),
    /// and somebody else signs in on it. The sign-in waits for the sign-out: when the last observer hears the
    /// end, with nobody signed in, no store holds anything of the first account, and nothing of it is there
    /// once the second is in; the shell is built anew.
    @Test func anotherAccountSigningInInsideASignOutsLastWordFindsNothingOfTheFirst() async throws {
        let auth = FakeAuthService()
        let dependencies = makeRoot(over: auth)
        let controller = dependencies.sessionController
        let first = try await registerFirstAccount(on: dependencies, over: auth)
        let traces = try await leaveTraces(in: dependencies)
        auth.signInResult = .success(AuthSession(user: MockUsers.user(for: .google)))
        let slow = SpySessionObserver()
        slow.holdsWillEnd = true
        controller.addObserver(slow)
        var stateWhenEnded: SessionState?
        var leftAtTheEnd: [String]?
        slow.onSessionEnd = {
            stateWhenEnded = controller.state
            leftAtTheEnd = leftovers(of: traces, in: dependencies)
        }

        let signingOut = Task { await controller.signOut() }
        try await lastWordsSaid(before: slow)
        let signingIn = Task { await controller.signIn(with: .google) }
        await drain()
        #expect(controller.state == .signedIn(first), "nobody signs in inside a sign-out")
        slow.releaseWillEnd()
        await signingOut.value
        let signedIn = await signingIn.value

        let second = try #require(controller.state.user)
        #expect(signedIn && second.id != first.id)
        #expect(slow.endCount == 1 && stateWhenEnded == .signedOut, "the end was told, with nobody signed in")
        let left = try #require(leftAtTheEnd)
        #expect(left.isEmpty, "every store had let go by the time the last observer heard the end: \(left)")
        expectNothingLeft(of: traces, in: dependencies)
        expectTheDevicesChoicesStay(in: dependencies)
    }

    /// The same person signing in again on the landing a sign-out drew is signed in once the sign-out is over,
    /// and stays signed in: the sign-out ends the session it was asked to end, not the next. Their rooms read
    /// again for the new session.
    @Test func theSamePersonSigningInAgainInsideTheLastWordStaysSignedIn() async throws {
        let dependencies = makePreviewDependencies()
        let controller = dependencies.sessionController
        await controller.signIn(with: .apple)
        let person = try #require(controller.state.user)
        let kickers = MockGroupFixtures.kickersID
        let before = try await dependencies.chatRepository.newest(groupID: kickers)
        let slow = SpySessionObserver()
        slow.holdsWillEnd = true
        controller.addObserver(slow)

        let signingOut = Task { await controller.signOut() }
        try await lastWordsSaid(before: slow)
        let signingIn = Task { await controller.signIn(with: .apple) }
        await drain()
        slow.releaseWillEnd()
        await signingOut.value
        let signedIn = await signingIn.value
        await drain()

        #expect(signedIn && controller.state == .signedIn(person), "signed in, and not signed out a moment later")
        #expect(slow.endCount == 1 && slow.signInsOverShell == [false])
        let again = try await dependencies.chatRepository.newest(groupID: kickers)
        #expect(again.items.map(\.id) == before.items.map(\.id) && !again.items.isEmpty)
    }
}
