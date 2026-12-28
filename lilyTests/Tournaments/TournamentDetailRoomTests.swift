import Foundation
import Testing
@testable import lily

/// The chat of a tournament past registration on the detail: where the caller stands to it (Mine's word, else the
/// room's own), a player's leave with the entry untouched, what a refused or unanswered leave leaves on screen,
/// and the chat opener. The way back is `TournamentDetailRoomReturnTests`.
@MainActor
struct TournamentDetailRoomTests {
    private typealias RoomWrite = FakeTournamentRepository.RoomWrite

    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Tuesday Table Tennis")
    private let me = TestFixtures.user.id
    private let playing = Tournament.fixture(status: .inProgress, entryCount: 2, myEntryId: "e1")
    private let room = SportGroup.tournamentRoomFixture()
    private let roomWithoutMe = SportGroup.tournamentRoomFixture(role: nil)

    /// A detail of the tournament the caller plays in, loaded; `inMine` puts its room into Mine first, as the shell's
    /// load does for a room the caller is in.
    private func loadedPlayer(inMine: Bool, context: GroupDetailContext = .standalone) async -> TournamentDetailViewModel {
        if inMine { await harness.loadGroups([room]) }
        let destination = TournamentDestination(id: "t", name: "Tuesday Table Tennis", context: context)
        return await harness.loadedDetailViewModel(playing, for: destination)
    }

    /// A detail of a player whom the room no longer holds, as the read after the load finds it.
    private func loadedOutOfTheRoom() async -> TournamentDetailViewModel {
        await harness.loadGroups([])
        harness.groupRepository.result = .success([roomWithoutMe])
        return await harness.loadedDetailViewModel(playing, for: destination)
    }

    // MARK: Where the caller stands

    @Test func aPlayerWhoseRoomMineHoldsIsInTheChatWithoutAskingTheRoom() async {
        let viewModel = await loadedPlayer(inMine: true)

        #expect(viewModel.roomStanding == .member)
        #expect(harness.groupRepository.fetchedGroupIDs.isEmpty, "Mine's word costs no request")
        #expect(viewModel.permissions.canOpenChat && viewModel.permissions.canLeaveRoom)
    }

    @Test func theRoomIsAskedWithTheDetailWhenMineDoesNotHoldIt() async {
        let viewModel = await loadedOutOfTheRoom()

        #expect(harness.groupRepository.fetchedGroupIDs == ["t"])
        #expect(viewModel.roomStanding == .left)
        #expect(viewModel.permissions.canRejoinRoom && !viewModel.permissions.canOpenChat)
        #expect(viewModel.tournament?.hasEntered == true, "the place in the tournament is not the room's")
        #expect(harness.logger.count(in: .tournaments, at: .debug, mentioning: "Tournament t", "does not hold the caller") == 1)
        #expect(harness.presentedError == nil)
    }

    /// A private room is not there for somebody outside it: the group read's 404 says "out" as well.
    @Test func aPrivateRoomThatIsNotThereForTheCallerHasLetThemGo() async {
        await harness.loadGroups([])

        let viewModel = await harness.loadedDetailViewModel(playing, for: destination)

        #expect(harness.groupRepository.fetchedGroupIDs == ["t"] && viewModel.roomStanding == .left)
        #expect(harness.presentedError == nil && harness.logs(.warning).isEmpty)
    }

    /// Mine is a bounded listing: a room it does not list may still hold the caller, and the room says so.
    @Test func aRoomMineDoesNotListMayStillHoldTheCaller() async {
        await harness.loadGroups([])
        harness.groupRepository.result = .success([room])

        let viewModel = await harness.loadedDetailViewModel(playing, for: destination)

        #expect(viewModel.roomStanding == .member && viewModel.permissions.canOpenChat)
        #expect(harness.groups.groups.isEmpty, "a read places nothing in Mine")
    }

    /// The first frame, before the room answered: a Mine that has not answered says nothing, one that answered
    /// without the room speaks for a departure, so no chat is offered that would not open.
    @Test func beforeTheRoomAnswersMinesSilenceSpeaksForADeparture() async {
        let viewModel = harness.makeDetailViewModel(for: playing.destination)
        #expect(viewModel.roomStanding == .member, "Mine has not answered in this run")

        await harness.loadGroups([])
        #expect(viewModel.roomStanding == .left && viewModel.permissions.canRejoinRoom)

        await harness.loadGroups([room])
        #expect(viewModel.roomStanding == .member, "Mine's word that the caller holds the room stands")
    }

    /// While registration is open the room goes with the entry, the organiser holds it throughout, and nobody else
    /// has one: nothing is asked.
    @Test func nothingIsAskedWhereTheRoomIsNotTheCallersOwnToLeave() async {
        let entrant = await harness.loadedDetailViewModel(.fixture(myEntryId: "e1"), for: destination)
        let organiser = await harness.loadedDetailViewModel(.fixture(status: .inProgress, organizerUserId: me), for: destination)
        let outsider = await harness.loadedDetailViewModel(.fixture(status: .inProgress), for: destination)

        #expect(harness.groupRepository.fetchedGroupIDs.isEmpty)
        #expect([entrant, organiser, outsider].allSatisfy { $0.roomStanding == .member && $0.room.read == nil })
        #expect(!outsider.permissions.canOpenChat && organiser.permissions.canOpenChat && entrant.permissions.canOpenChat)
    }

    @Test func aFailedReadOfTheRoomChangesNothingAndReportsNothing() async {
        harness.groupRepository.thrownError = AppError.network

        let viewModel = await harness.loadedDetailViewModel(playing, for: destination)

        #expect(viewModel.room.read == nil && viewModel.roomStanding == .member)
        #expect(viewModel.detail != nil && harness.presentedError == nil)
        #expect(harness.logger.count(in: .tournaments, at: .warning, mentioning: "Could not ask the chat", "tournament t") == 1)
    }

    /// The room's answer is the asker's: one that lands after the account changed tells the next caller nothing.
    @Test func anAnswerOfTheRoomForAPreviousCallerIsDropped() async {
        harness.repository.details["t"] = .fixture(tournament: playing)
        harness.groupRepository.result = .success([roomWithoutMe])
        harness.groupRepository.holdsFetches = true
        let viewModel = harness.makeDetailViewModel(for: destination)
        async let load = viewModel.load()
        await settle(until: { harness.groupRepository.fetchedGroupIDs == ["t"] })

        harness.identity.currentUserID = "u-next"
        harness.groupRepository.releaseFetches()
        _ = await load

        #expect(viewModel.room.read == nil)
    }

    // MARK: Leaving

    @Test func leavingTheChatKeepsTheEntryAndEndsTheRoomOnThisDevice() async {
        let viewModel = await loadedPlayer(inMine: true)

        await viewModel.leaveRoom()

        #expect(harness.repository.roomWrites == [RoomWrite(kind: .leave, id: "t", userID: me)])
        #expect(harness.rooms.endedRoomIDs == ["t"], "the room goes everywhere at once, a chat under the screen included")
        #expect(viewModel.roomStanding == .left && viewModel.tournament?.hasEntered == true)
        let permissions = viewModel.permissions
        #expect(permissions.canRejoinRoom && !permissions.canOpenChat && !permissions.canLeaveRoom)
        #expect(!viewModel.closesWithItsChat, "a detail that stands alone stays: the caller still plays")
        #expect(harness.repository.fetchedIDs.count == 1, "the detail did not change, so it is not read again")
        #expect(harness.logger.count(in: .tournaments, at: .info, mentioning: "Tournament t", "left its chat") == 1)
        #expect(harness.presentedError == nil)
    }

    /// Reached from the chat itself, the detail is that chat's info screen: it closes with the chat, as a group
    /// chat's does.
    @Test func leavingFromTheChatsOwnDetailClosesTheScreen() async {
        let viewModel = await loadedPlayer(inMine: true, context: .fromChat)
        #expect(viewModel.permissions.canLeaveRoom && !viewModel.permissions.canOpenChat)

        await viewModel.leaveRoom()

        #expect(viewModel.closesWithItsChat && harness.rooms.endedRoomIDs == ["t"])
    }

    @Test func whoHasNoRoomOfTheirOwnSendsNoLeave() async {
        await harness.loadGroups([room])
        let entrant = await harness.loadedDetailViewModel(.fixture(myEntryId: "e1"), for: destination)
        let organiser = await harness.loadedDetailViewModel(.fixture(status: .inProgress, organizerUserId: me, myEntryId: "e1"),
                                                            for: destination)

        await entrant.leaveRoom()
        await organiser.leaveRoom()
        await organiser.rejoinRoom()

        #expect(harness.repository.roomWrites.isEmpty && harness.rooms.endedRoomIDs.isEmpty)
    }

    /// The backend commits before it answers: a leave whose answer was lost is read off the room.
    @Test func aLeaveWhoseAnswerWasLostIsReadOffTheRoom() async {
        let viewModel = await loadedPlayer(inMine: true)
        harness.groupRepository.result = .success([roomWithoutMe])
        harness.repository.lostAnswerError = AppError.network

        await viewModel.leaveRoom()

        #expect(harness.presentedError == nil, "the leave landed; nothing to report")
        #expect(viewModel.roomStanding == .left && harness.rooms.endedRoomIDs == ["t"])
        #expect(harness.logger.count(in: .tournaments, at: .info, mentioning: "Leave chat for tournament t", "landed") == 1)
        #expect(harness.logger.count(in: .tournaments, at: .info, mentioning: "Tournament t", "left its chat") == 1)
    }

    @Test func aLeaveThatDidNotLandIsReportedAndTheChatStays() async {
        let viewModel = await loadedPlayer(inMine: true)
        harness.repository.lostAnswerError = AppError.network

        await viewModel.leaveRoom()

        #expect(harness.presentedError == .network)
        #expect(viewModel.roomStanding == .member && viewModel.permissions.canLeaveRoom)
        #expect(harness.rooms.endedRoomIDs.isEmpty)
    }

    /// A refusal a stale screen earned shows the fresh detail first: a tournament that is gone closes the screen.
    @Test func aLeaveOfATournamentThatIsGoneMarksItGone() async {
        let viewModel = await loadedPlayer(inMine: true)
        harness.repository.details["t"] = nil
        harness.repository.actionError = AppError.tournamentNotFound

        await viewModel.leaveRoom()

        #expect(viewModel.isGone && harness.presentedError == .tournamentNotFound)
        #expect(harness.logs(.warning).contains { $0.contains("Leave chat for tournament t failed") })
    }

    // MARK: The chat opener

    /// Mine's copy may be behind (the caller left on another device): the room's own answer wins, the chat is not
    /// opened and the stale copy goes, so the bar offers the way back.
    @Test func aChatThatNoLongerHoldsThePlayerIsNotOpened() async {
        let viewModel = await loadedPlayer(inMine: true)
        harness.groupRepository.result = .success([roomWithoutMe])

        await viewModel.openChat()

        #expect(viewModel.openedRoom == nil && harness.presentedError == nil)
        #expect(viewModel.roomStanding == .left && viewModel.permissions.canRejoinRoom)
        #expect(harness.rooms.endedRoomIDs == ["t"], "Mine's stale copy goes with it")
        #expect(harness.logger.count(in: .tournaments, at: .info, mentioning: "does not hold the caller", "nothing opened") == 1)
    }

    @Test func aPrivateChatThatIsNotThereAnyMoreSaysSoAndOffersTheWayBack() async {
        let viewModel = await loadedPlayer(inMine: true)
        harness.groupRepository.result = .success([])

        await viewModel.openChat()

        #expect(harness.presentedError == .tournamentChatUnavailable && viewModel.openedRoom == nil)
        #expect(viewModel.roomStanding == .left)
    }

    @Test func aChatThatHoldsThePlayerOpensAsBefore() async {
        let viewModel = await loadedPlayer(inMine: true)

        await viewModel.openChat()

        #expect(viewModel.openedRoom == room && viewModel.roomStanding == .member)
        #expect(harness.rooms.endedRoomIDs.isEmpty)
    }
}
