import Foundation
import SwiftUI
import Testing
@testable import lily

/// Answers that open a screen or keep a room, outside Coaches: an accepted invite, the group behind a notice,
/// the game and the tournament behind a reminder, a conversation and the room behind an event or a tournament.
/// Each is for the caller who asked. One that the backend answers after their session opens nothing and keeps
/// nothing: the next person to sign in would find the page waiting on a tab, and the room in their Chats.
@MainActor
struct AwaitedAnswerCallerTests {
    private typealias Leave = @MainActor (FakeIdentityProvider, AppNavigation) -> Void

    /// How a caller's session ends during a wait: a sign-out, another account signed in after it, and the
    /// same person signed in again, who stands in a new shell.
    private static let leaves: [(name: String, leave: Leave)] = [
        ("signed out", { identity, navigation in
            identity.currentUserID = nil
            navigation.sessionDidEnd()
        }),
        ("another account", { identity, navigation in
            navigation.sessionDidEnd()
            identity.currentUserID = "someone-else"
        }),
        ("the same person, signed in again", { _, navigation in navigation.sessionDidEnd() })
    ]

    /// Where the shell stands, as a landing would move it.
    @MainActor
    private struct Shell: Equatable {
        let tab: AppTab
        let home: NavigationPath
        let chat: NavigationPath

        init(_ navigation: AppNavigation) {
            (tab, home, chat) = (navigation.selectedTab, navigation.homePath, navigation.chatPath)
        }
    }

    // MARK: The inbox

    /// A group invite: the card, the room in Mine and the chat are all the acceptance's.
    @Test func anAcceptanceAnsweredAfterTheCallersSessionKeepsAndOpensNothing() async {
        for (name, leave) in Self.leaves {
            let harness = GroupHarness()
            let invite = InboxItem.invite(id: "i1", groupID: "g3")
            let viewModel = await harness.openInbox([invite])
            harness.inboxRepository.holdsRequests = true

            let accepting = Task { await viewModel.accept(invite) }
            await settle(until: { harness.inboxRepository.isHolding })
            leave(harness.identity, harness.navigation)
            let left = Shell(harness.navigation)
            harness.inboxRepository.releaseRequests()
            await accepting.value

            #expect(harness.inboxRepository.acceptedItemIDs == ["i1"], "the premise, \(name): the accept was sent")
            #expect(harness.store.groups.isEmpty, "\(name): the room went into the next person's Mine")
            #expect(harness.inbox.items.first?.invite?.status == .pending, "\(name): the card was changed")
            #expect(Shell(harness.navigation) == left, "\(name): the chat was opened")
            #expect(harness.presentedError == nil)
        }
    }

    /// A tournament's acceptance leads on after a second wait, Mine's reload: the caller may leave during
    /// that one too.
    @Test func aTournamentsAcceptanceOpensNothingOnceTheCallerLeftDuringMinesReload() async {
        let harness = GroupHarness()
        let invite = InboxItem.tournamentInvite(id: "i1", tournamentID: "t1")
        harness.inboxRepository.acceptedTournament = .fixture(id: "t1", name: "Padel Open", myEntryId: "e9")
        let viewModel = await harness.openInbox([invite])
        harness.repository.holdsRequests = true

        let accepting = Task { await viewModel.accept(invite) }
        await settle(until: { harness.repository.isHolding })
        harness.navigation.sessionDidEnd()
        let left = Shell(harness.navigation)
        harness.repository.releaseRequests()
        await accepting.value

        #expect(harness.repository.requestedScopes == [.mine], "the premise: Mine was being read")
        #expect(Shell(harness.navigation) == left, "the tournament was opened for whoever comes next")
    }

    /// An event's acceptance fetches the game's room after Mine's reload and places it: not for whoever came
    /// after, and the detail does not open for them either.
    @Test func anEventsAcceptancePlacesNoRoomAndOpensNothingOnceTheCallerLeftDuringTheRoomsFetch() async {
        let harness = GroupHarness()
        let invite = InboxItem.eventInvite(id: "i1", eventID: "e1", title: "Sunset 5-a-side")
        harness.inboxRepository.acceptedEvent = .fixture(id: "e1", title: "Sunset 5-a-side", isJoined: true)
        let viewModel = await harness.openInbox([invite])
        harness.repository.holdsFetches = true

        let accepting = Task { await viewModel.accept(invite) }
        await settle(until: { harness.repository.fetchHold.isHolding })
        harness.repository.result = .success([SportGroup.eventRoomFixture(id: "e1", role: .member)])
        harness.identity.currentUserID = nil
        harness.navigation.sessionDidEnd()
        harness.store.sessionDidEnd()
        let left = Shell(harness.navigation)
        harness.repository.releaseFetches()
        await accepting.value

        #expect(harness.repository.fetchedGroupIDs == ["e1"], "the premise: the room was being fetched")
        #expect(harness.store.groups.isEmpty, "the room went into the next person's Mine")
        #expect(Shell(harness.navigation) == left, "the game was opened for whoever comes next")
    }

    /// The ownership notice reads Mine first: neither the group nor the popup about one Mine never learnt is
    /// for whoever came after.
    @Test func theGroupBehindANoticeIsNotOpenedNorMissedForTheNextCaller() async {
        for served in [[SportGroup.fixture(id: "g9")], []] {
            let harness = GroupHarness()
            let notice = InboxItem.groupOwnershipTransferred(id: "n1", groupID: "g9")
            let viewModel = await harness.openInbox([notice])
            harness.repository.result = .success(served)
            harness.repository.holdsRequests = true

            let opening = Task { await viewModel.openGroup(for: notice) }
            await settle(until: { harness.repository.isHolding })
            harness.navigation.sessionDidEnd()
            let left = Shell(harness.navigation)
            harness.repository.releaseRequests()
            await opening.value

            #expect(Shell(harness.navigation) == left && harness.presentedError == nil, "served \(served.count)")
            #expect(harness.logger.count(in: .cache, at: .debug, mentioning: "g9", "n1", "dropped") == 1)
        }
    }

    // MARK: The openers behind a reminder

    @Test func aGameFetchedForAReminderOpensOnlyForTheCallerWhoTapped() async {
        for (name, leave) in Self.leaves {
            let push = PushHarness()
            push.events.result = .success([.fixture(id: "e1")])
            push.events.holdsRequests = true
            let opener = push.makeOpener()

            let opening = Task { await opener.open(eventID: "e1", from: "a reminder") }
            await settle(until: { push.events.isHolding })
            leave(push.identity, push.navigation)
            let left = Shell(push.navigation)
            push.events.releaseRequests()

            #expect(await opening.value == false, "\(name)")
            #expect(Shell(push.navigation) == left, "\(name): the game was opened for whoever comes next")
        }
    }

    /// A game that is gone says so to the caller who tapped, not to the next one.
    @Test func aGameThatIsGoneIsNotReportedToTheNextCaller() async {
        let push = PushHarness()
        push.events.result = .success([])
        push.events.holdsRequests = true
        let opener = push.makeOpener()

        let opening = Task { await opener.open(eventID: "e1", from: "a reminder") }
        await settle(until: { push.events.isHolding })
        push.navigation.sessionDidEnd()
        push.events.releaseRequests()

        #expect(await opening.value == false && push.errorCenter.current == nil)
        #expect(push.logger.count(in: .events, at: .warning) == 0, "nothing was reported, so nothing is warned of")
    }

    @Test func aTournamentFetchedForAReminderOpensOnlyForTheCallerWhoTapped() async {
        for (name, leave) in Self.leaves {
            let push = PushHarness()
            push.tournaments.details["t1"] = .fixture(tournament: .fixture(id: "t1", name: "Kickers Cup"))
            push.tournaments.holdsRequests = true
            let opener = push.makeTournamentOpener()

            let opening = Task { await opener.open(tournamentID: "t1", matchID: nil, from: "a reminder") }
            await settle(until: { push.tournaments.isHolding })
            leave(push.identity, push.navigation)
            let left = Shell(push.navigation)
            push.tournaments.releaseRequests()

            #expect(await opening.value == false, "\(name)")
            #expect(Shell(push.navigation) == left, "\(name): the tournament was opened for whoever comes next")
            #expect(push.tournamentDetails.detail(id: "t1") == nil, "\(name): the detail was kept for whoever comes next")
        }
    }

    // MARK: Conversations and rooms

    /// The conversation is not put into Mine, which is the next person's by then, and nothing is answered.
    @Test func aConversationAnsweredAfterTheCallersSessionIsNotKept() async {
        for (name, leave) in Self.leaves {
            let harness = GroupHarness()
            let users = FakeUserRepository()
            users.holdsRequests = true
            let starter = ConversationStarter(repository: users,
                                              myGroups: harness.store,
                                              places: harness.places,
                                              errorCenter: harness.errorCenter,
                                              logger: harness.logger,
                                              tryAgainDelay: .zero)

            let starting = Task { await starter.start(with: "u-2") }
            await settle(until: { users.isHolding })
            leave(harness.identity, harness.navigation)
            users.releaseRequests()

            #expect(await starting.value == nil, "\(name): the conversation was answered")
            #expect(users.conversationRequests == ["u-2"], "the premise: it was asked for")
            #expect(harness.store.groups.isEmpty, "\(name): the conversation stands in the next person's Chats")
            #expect(harness.presentedError == nil)
        }
    }

    /// The room behind an event or a tournament is placed in Mine for the member who asked, and for nobody
    /// else.
    @Test func aRoomAnsweredAfterTheCallersSessionIsNotKept() async throws {
        for (name, leave) in Self.leaves {
            let harness = GroupHarness()
            harness.repository.result = .success([SportGroup.eventRoomFixture(id: "e1", role: .member)])
            harness.repository.holdsFetches = true
            let opener = RoomChatOpener(groupRepository: harness.repository, myGroups: harness.store, places: harness.places)

            let opening = Task { try await opener.room(id: "e1", whenUnavailable: .eventChatUnavailable) }
            await settle(until: { harness.repository.fetchHold.isHolding })
            leave(harness.identity, harness.navigation)
            harness.repository.releaseFetches()

            #expect(try await opening.value == nil, "\(name): the room was handed back")
            #expect(harness.store.groups.isEmpty, "\(name): the room stands in the next person's Chats")
        }
    }

    @Test func aRoomAnsweredForTheCallerWhoAskedIsPlacedAndHandedBack() async throws {
        let harness = GroupHarness()
        let room = SportGroup.eventRoomFixture(id: "e1", role: .member)
        harness.repository.result = .success([room])
        let opener = RoomChatOpener(groupRepository: harness.repository, myGroups: harness.store, places: harness.places)

        #expect(try await opener.room(id: "e1", whenUnavailable: .eventChatUnavailable) == room)
        #expect(harness.store.groups == [room])
    }
}
