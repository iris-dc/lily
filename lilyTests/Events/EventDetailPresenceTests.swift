import Foundation
import Testing
@testable import lily

/// Whether the game on the detail is still there for the caller: a change made elsewhere is followed by a read, a
/// game the backend no longer answers closes the screen, takes its room out of Mine and tells every list of games.
@MainActor
struct EventDetailPresenceTests {
    private let host = EventParticipant.fixture(userId: "host", displayName: "Marta", isHost: true)
    private let you = EventParticipant.fixture(userId: TestFixtures.user.id, displayName: "Test Person")
    private let joined = SportEvent.fixture(capacity: 4, participants: 2, hostUserId: "host", isJoined: true)

    private func makeHarness(event: SportEvent? = nil) -> EventDetailHarness {
        EventDetailHarness(event: event ?? joined)
    }

    /// The game with the caller out of it, as a host's removal leaves it.
    private var withoutTheCaller: SportEvent { joined.updatingParticipation(count: 1, isJoined: false) }

    // MARK: A change from elsewhere

    /// Opening the detail asks for nothing, whatever the tracker stood at; the next change is another screen's.
    @Test func theVersionTheDetailOpenedAtAsksForNothing() async {
        let harness = makeHarness()
        harness.eventChanges.recordChange()

        await harness.viewModel.followChanges()
        await harness.viewModel.followChanges()

        #expect(harness.repository.fetchedEventIDs.isEmpty)
    }

    /// The host took the caller out (their room left Mine, the tracker moved): the game is read again and shows
    /// them out, with the roster; the list behind is not told a second time.
    @Test func aChangeElsewhereReadsTheGameAndTheRosterAgain() async {
        let harness = makeHarness()
        await harness.viewModel.followChanges()
        harness.repository.result = .success([withoutTheCaller])
        harness.repository.participantsResult = .success([host])

        harness.eventChanges.recordChange()
        await harness.viewModel.followChanges()

        #expect(harness.repository.fetchedEventIDs == ["e"] && harness.repository.participantsRequests == ["e"])
        #expect(harness.viewModel.event == withoutTheCaller && harness.viewModel.participation == .join)
        #expect(harness.viewModel.participants == [host] && harness.replaced.isEmpty)
        #expect(harness.logger.count(in: .events, at: .info, mentioning: "read again", "a change elsewhere") == 1)

        await harness.viewModel.followChanges()
        #expect(harness.repository.fetchedEventIDs == ["e"], "one read per change")
    }

    /// A read that brings the same game changes nothing and loads no roster.
    @Test func aChangeThatIsNotThisGamesCostsOneRead() async {
        let harness = makeHarness()
        await harness.viewModel.followChanges()

        harness.eventChanges.recordChange()
        await harness.viewModel.followChanges()

        #expect(harness.repository.fetchedEventIDs == ["e"] && harness.repository.participantsRequests.isEmpty)
        #expect(harness.viewModel.event == joined)
    }

    /// The detail's own join and leave move the tracker through the list and through Mine; neither costs a read.
    @Test func theDetailsOwnWritesAreNotFollowed() async {
        let harness = makeHarness(event: .fixture(capacity: 4, participants: 1, hostUserId: "host", isJoined: false))
        await harness.viewModel.followChanges()

        await harness.viewModel.join()
        #expect(harness.eventChanges.version == 1, "the list took the change")
        await harness.viewModel.followChanges()
        #expect(harness.repository.fetchedEventIDs.isEmpty)

        // Mine still lists the room when it is read again after the leave: the detail takes it out itself.
        harness.groupRepository.result = .success([.eventRoomFixture(id: "e", role: .member)])
        await harness.viewModel.leave()
        #expect(!harness.groups.groups.contains { $0.id == "e" })
        #expect(harness.eventChanges.version == 3, "the list's, and the room leaving Mine")
        await harness.viewModel.followChanges()
        #expect(harness.repository.fetchedEventIDs.isEmpty, "the room leaving Mine is this screen's own doing")
    }

    /// A read cancelled with the view's task settled nothing: the change is heard again on return.
    @Test func aCancelledReadIsMadeAgain() async {
        let harness = makeHarness()
        await harness.viewModel.followChanges()
        harness.eventChanges.recordChange()
        harness.repository.thrownError = CancellationError()

        await harness.viewModel.followChanges()
        #expect(!harness.viewModel.isGone && harness.errorCenter.current == nil)

        harness.repository.thrownError = nil
        harness.repository.result = .success([withoutTheCaller])
        await harness.viewModel.followChanges()
        #expect(harness.repository.fetchedEventIDs == ["e", "e"] && harness.viewModel.event == withoutTheCaller)
    }

    /// A read that fails for another reason is a warning, never a popup: nothing was asked of the screen.
    @Test func aFailedReadIsQuiet() async {
        let harness = makeHarness()
        await harness.viewModel.followChanges()
        harness.eventChanges.recordChange()
        harness.repository.result = .failure(.network)

        await harness.viewModel.followChanges()

        #expect(harness.errorCenter.current == nil && !harness.viewModel.isGone)
        #expect(harness.logger.count(in: .events, at: .warning, mentioning: "Could not read event e again") == 1)
    }

    // MARK: A game that is gone

    /// A private group's game after the caller left the group: read again, it is not there. The screen closes
    /// without a popup, the room leaves Mine and the lists are told.
    @Test func aGameGoneForTheCallerClosesTheDetailQuietly() async {
        let harness = makeHarness()
        harness.groups.add(.eventRoomFixture(id: "e", role: .member))
        await harness.viewModel.followChanges()
        let before = harness.eventChanges.version
        harness.repository.result = .success([])

        harness.eventChanges.recordChange()
        await harness.viewModel.followChanges()

        #expect(harness.viewModel.isGone && harness.errorCenter.current == nil)
        #expect(!harness.groups.groups.contains { $0.id == "e" })
        #expect(harness.eventChanges.version > before + 1, "every list of games reads again")
        #expect(harness.logger.count(in: .events, at: .info, mentioning: "no longer there", "closing its detail") == 1)

        await harness.viewModel.followChanges()
        #expect(harness.repository.fetchedEventIDs == ["e"], "a game that is gone asks for nothing more")
    }

    /// The roster's load meets the same answer when the detail appears: said in the popup, and the screen closes.
    @Test func aRosterThatIsGoneSaysSoAndClosesTheDetail() async {
        let harness = makeHarness()
        harness.repository.participantsResult = .failure(.eventNotFound)

        await harness.viewModel.loadParticipants()

        #expect(harness.viewModel.isGone && harness.errorCenter.current?.error == .eventNotFound)
        #expect(harness.eventChanges.version == 1)
    }

    /// Leaving a game that is no longer there: the backend lets the caller out and answers 404. Said, closed, and
    /// nothing is read back of a game that is gone.
    @Test func aLeaveAnsweredAsGoneClosesTheDetail() async {
        let harness = makeHarness()
        harness.repository.participationError = AppError.eventNotFound

        await harness.viewModel.leave()

        #expect(harness.viewModel.isGone && harness.errorCenter.current?.error == .eventNotFound)
        #expect(harness.repository.fetchedEventIDs.isEmpty && !harness.viewModel.isBusy)
        #expect(harness.logger.count(in: .events, at: .warning, mentioning: "Leave for event e failed") == 1)
        #expect(harness.logger.messages(in: .events, at: .error).isEmpty, "a game that is gone is a state, not a fault")
    }

    /// The chat of a game that is gone cannot be answered either: the game is asked for before the popup, and the
    /// screen closes with it.
    @Test func aChatThatCannotBeOpenedAsksWhetherTheGameIsThere() async {
        let harness = makeHarness()
        harness.repository.result = .success([])

        await harness.viewModel.openChat()

        #expect(harness.errorCenter.current?.error == .eventChatUnavailable)
        #expect(harness.repository.fetchedEventIDs == ["e"] && harness.viewModel.isGone)
    }

    /// The host took the caller out and the caller taps Join: the refusal speaks of the game, and the screen stays.
    @Test func aJoinAfterTheHostsRemovalSaysSo() async {
        let harness = makeHarness(event: withoutTheCaller)
        harness.repository.participationError = AppError.eventRemoval(.removedByHost)

        await harness.viewModel.join()

        #expect(harness.errorCenter.current?.error == .eventRemoval(.removedByHost))
        #expect(!harness.viewModel.isGone && harness.viewModel.participation == .join)
        #expect(harness.repository.fetchedEventIDs.isEmpty, "the refusal leaves nothing to read back")
        #expect(harness.logger.count(in: .events, at: .warning, mentioning: "Join for event e failed") == 1)
        #expect(harness.logger.messages(in: .events, at: .error).isEmpty, "the host's removal is a state, not a fault")
        let message = ErrorMessageMapper.message(for: .eventRemoval(.removedByHost))
        #expect(message.title == "You can't join this event" && message.body == "The host removed you from this event.")
    }

    // MARK: A guest of a private group's game

    /// Only the group's members invite into its game: somebody who came by an invite plays and chats. Judged once
    /// Mine has answered, so a member is never read as a guest before it did.
    @Test func aGuestOfPrivateGroupsGameDoesNotInvite() async {
        let crew = EventGroupRef(id: "g-crew", name: "Crew", visibility: .private, isDeleted: false)
        let harness = makeHarness(event: .fixture(capacity: 4, participants: 2, hostUserId: "host", isJoined: true, group: crew))
        #expect(!harness.viewModel.isGuest && harness.viewModel.permissions.canInvite, "Mine has not answered yet")

        await harness.groups.reload()
        #expect(harness.viewModel.isGuest && !harness.viewModel.permissions.canInvite)
        #expect(harness.viewModel.permissions.canOpenChat, "a guest still chats")

        harness.groups.add(.fixture(id: "g-crew", visibility: .private, role: .member))
        #expect(!harness.viewModel.isGuest && harness.viewModel.permissions.canInvite)

        let open = EventGroupRef(id: "g-open", name: "Open", visibility: .public, isDeleted: false)
        let inPublic = makeHarness(event: .fixture(capacity: 4, participants: 2, hostUserId: "host", isJoined: true, group: open))
        await inPublic.groups.reload()
        #expect(!inPublic.viewModel.isGuest && inPublic.viewModel.permissions.canInvite, "a public group's game is anyone's")
    }
}
