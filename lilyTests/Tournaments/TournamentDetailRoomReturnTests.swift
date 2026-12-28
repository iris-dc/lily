import Foundation
import Testing
@testable import lily

/// A player's way back into the chat of a tournament past registration: the return and what it places in Mine,
/// a return the organiser's removal refuses and when it is offered again, the room's arrival limit, a lost answer.
@MainActor
struct TournamentDetailRoomReturnTests {
    private typealias RoomWrite = FakeTournamentRepository.RoomWrite

    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Tuesday Table Tennis")
    private let me = TestFixtures.user.id
    private let playing = Tournament.fixture(status: .inProgress, entryCount: 2, myEntryId: "e1")
    private let room = SportGroup.tournamentRoomFixture()
    private let roomWithoutMe = SportGroup.tournamentRoomFixture(role: nil)

    /// A detail of a player whom the room no longer holds, as the read after the load finds it.
    private func loadedOutOfTheRoom() async -> TournamentDetailViewModel {
        await harness.loadGroups([])
        harness.groupRepository.result = .success([roomWithoutMe])
        return await harness.loadedDetailViewModel(playing, for: destination)
    }

    @Test func comingBackSendsTheCallersOwnIdAndPlacesTheRoomInMine() async {
        let viewModel = await loadedOutOfTheRoom()
        harness.groupRepository.result = .success([room])

        await viewModel.rejoinRoom()

        #expect(harness.repository.roomWrites == [RoomWrite(kind: .rejoin, id: "t", userID: me)])
        #expect(viewModel.roomStanding == .member)
        #expect(viewModel.permissions.canOpenChat && viewModel.permissions.canLeaveRoom && !viewModel.permissions.canRejoinRoom)
        #expect(harness.groups.groups.map(\.id) == ["t"], "the Chats tab lists the room at once")
        #expect(harness.logger.count(in: .tournaments, at: .info, mentioning: "Tournament t", "back in its chat") == 1)
        #expect(harness.presentedError == nil)
    }

    /// A removal that stands refuses the return: it is said once, and the screen stops offering it over the
    /// write's own read of the room, which answers "out" as it does for a departure.
    @Test func aReturnTheOrganiserClosedIsRememberedAndOfferedNoMore() async {
        let viewModel = await loadedOutOfTheRoom()
        harness.repository.actionError = AppError.tournamentRoom(.removedFromChat)

        await viewModel.rejoinRoom()

        #expect(harness.presentedError == .tournamentRoom(.removedFromChat))
        #expect(viewModel.roomStanding == .removed)
        let permissions = viewModel.permissions
        #expect(!permissions.canRejoinRoom && !permissions.canOpenChat && !permissions.canLeaveRoom)
        #expect(harness.logs(.warning).contains { $0.contains("Rejoin chat for tournament t failed") })
        #expect(harness.logs(.error).isEmpty, "a refusal the screen expects is no fault")

        harness.repository.actionError = nil
        await viewModel.rejoinRoom()
        #expect(harness.repository.roomWrites.count == 1, "nothing is sent for a way back that is closed")
    }

    /// The organiser may let the player back, and the room says "out" before and after: a read the reader asked
    /// for offers the return again, and the organiser's undo lets it through.
    @Test func aReadTheReaderAskedForOffersARefusedReturnAgain() async {
        let viewModel = await loadedOutOfTheRoom()
        harness.repository.actionError = AppError.tournamentRoom(.removedFromChat)
        await viewModel.rejoinRoom()
        #expect(viewModel.roomStanding == .removed)

        await viewModel.load(askedByReader: true)

        #expect(viewModel.roomStanding == .left && viewModel.permissions.canRejoinRoom)

        harness.repository.actionError = nil
        harness.groupRepository.result = .success([room])
        await viewModel.rejoinRoom()

        #expect(harness.repository.roomWrites.count == 2, "the return is sent once more")
        #expect(viewModel.roomStanding == .member && viewModel.permissions.canOpenChat)
    }

    /// A read the screen owes itself (a change elsewhere, the app in front again) is not the reader's ask: the
    /// button does not come back by itself to be refused again.
    @Test func aReadTheScreenOwesItselfKeepsARefusedReturnClosed() async {
        let viewModel = await loadedOutOfTheRoom()
        harness.repository.actionError = AppError.tournamentRoom(.removedFromChat)
        await viewModel.rejoinRoom()
        let fetches = harness.groupRepository.fetchedGroupIDs.count

        harness.changes.recordChange()
        await viewModel.loadIfNeeded()

        #expect(harness.groupRepository.fetchedGroupIDs.count == fetches + 1, "the room was asked again")
        #expect(viewModel.roomStanding == .removed && !viewModel.permissions.canRejoinRoom)
    }

    /// The room's arrival limit: said with its wait, and the way back stays for later. No detail explains it, so
    /// none is read.
    @Test func aRateLimitedReturnIsReportedAndTheWayBackStays() async {
        let viewModel = await loadedOutOfTheRoom()
        harness.repository.actionError = AppError.rateLimited(retryAfter: 120)

        await viewModel.rejoinRoom()

        #expect(harness.presentedError == .rateLimited(retryAfter: 120))
        #expect(viewModel.roomStanding == .left && viewModel.permissions.canRejoinRoom)
        #expect(harness.repository.fetchedIDs.count == 1)
        #expect(harness.logs(.error).isEmpty)
    }

    @Test func aReturnWhoseAnswerWasLostIsReadOffTheRoom() async {
        let viewModel = await loadedOutOfTheRoom()
        harness.groupRepository.result = .success([room])
        harness.repository.lostAnswerError = AppError.network

        await viewModel.rejoinRoom()

        #expect(harness.presentedError == nil && viewModel.roomStanding == .member)
        #expect(harness.groups.groups.map(\.id) == ["t"])
    }
}
