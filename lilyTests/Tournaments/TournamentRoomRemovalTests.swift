import Foundation
import Testing
@testable import lily

/// The organiser's removal of a player from the chat of a tournament past registration, on the detail and its
/// roster: whom it is offered for, what it sends, and what a refusal or a lost answer leaves on screen.
@MainActor
struct TournamentRoomRemovalTests {
    private typealias RoomWrite = FakeTournamentRepository.RoomWrite

    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Kickers Cup")
    private let me = TestFixtures.user.id
    private let marta = EntryMember(userId: "seed-marta", displayName: "Marta")
    private let dev = EntryMember(userId: "u-2", displayName: "Dev")
    private let kuba = EntryMember(userId: EntryMember.manualID(forClientMemberID: "c1"), displayName: "Kuba", manual: true)
    private let erased = EntryMember(userId: "u-9", displayName: "Deleted user", deleted: true)

    private var team: TournamentEntry {
        .fixture(id: "e1", name: "Görli Giants", captainUserId: marta.userId, members: [marta, dev, kuba, erased])
    }

    /// A detail of a team tournament, loaded; the caller organises it unless told otherwise, and may play in it.
    private func loaded(_ status: TournamentStatus = .inProgress,
                        organizer: String? = nil,
                        playing: Bool = false) async -> TournamentDetailViewModel {
        let mine = TournamentEntry.fixture(id: "e-mine", name: "Late Bloomers", captainUserId: me, seed: 2)
        let tournament = Tournament.fixture(status: status,
                                            teamSize: 5,
                                            entryCount: playing ? 2 : 1,
                                            organizerUserId: organizer ?? me,
                                            myEntryId: playing ? mine.id : nil)
        return await harness.loadedDetailViewModel(tournament, entries: playing ? [team, mine] : [team], for: destination)
    }

    @Test func theOrganiserIsOfferedEveryPlayerWithAnAccountButThemselves() async {
        let viewModel = await loaded(playing: true)

        #expect(viewModel.mayRemoveFromRoom(dev) && viewModel.mayRemoveFromRoom(marta))
        #expect(!viewModel.mayRemoveFromRoom(kuba), "a hand-added player has no account and no place in the chat")
        #expect(!viewModel.mayRemoveFromRoom(erased), "a deleted account is nobody to take out")
        #expect(!viewModel.mayRemoveFromRoom(EntryMember(userId: me, displayName: "Me")), "never themselves")
    }

    @Test func nobodyIsOfferedWhileRegistrationIsOpenOrToAnyoneButTheOrganiser() async {
        let registration = await loaded(.registration)
        #expect(!registration.mayRemoveFromRoom(dev), "an entry is removed instead")

        let player = await loaded(organizer: "seed-noor", playing: true)
        #expect(!player.mayRemoveFromRoom(dev))
        await player.removeFromRoom(dev)
        #expect(harness.repository.roomWrites.isEmpty)
    }

    @Test func theRemovalNamesThePlayerKeepsTheirEntryAndIsNotOfferedAgainHere() async {
        let viewModel = await loaded()

        await viewModel.removeFromRoom(dev)

        #expect(harness.repository.roomWrites == [RoomWrite(kind: .remove, id: "t", userID: "u-2")])
        #expect(viewModel.detail?.entry(id: "e1")?.contains(userID: "u-2") == true, "the player stays in the tournament")
        #expect(!viewModel.mayRemoveFromRoom(dev) && viewModel.mayRemoveFromRoom(marta))
        #expect(harness.logger.count(in: .tournaments, at: .info, mentioning: "Tournament t", "u-2 taken out of its chat") == 1)
        #expect(harness.presentedError == nil && harness.rooms.endedRoomIDs.isEmpty)
        #expect(harness.repository.fetchedIDs.count == 1 && harness.groupRepository.fetchedGroupIDs.isEmpty)
        #expect(harness.repository.removalListReads == 2, "the list is read with the detail and after the removal")
        #expect(viewModel.removalToLetBack(dev)?.displayName == "Dev", "the way back is offered where the removal was")

        await viewModel.removeFromRoom(dev)
        #expect(harness.repository.roomWrites.count == 1, "nothing is sent twice from one screen")
    }

    /// A stale screen: somebody who is the organiser no longer on the backend's word. The fresh detail is shown
    /// before the popup, as after every refused tournament write.
    @Test func aRefusedRemovalShowsTheFreshDetailBeforeItsPopup() async {
        let viewModel = await loaded()
        harness.repository.actionError = AppError.notOrganizer

        await viewModel.removeFromRoom(dev)

        #expect(harness.presentedError == .notOrganizer)
        #expect(harness.repository.fetchedIDs.count == 2, "one load, one read-back")
        #expect(viewModel.mayRemoveFromRoom(dev), "nothing was taken out")
        #expect(harness.logs(.warning).contains { $0.contains("Remove from chat for tournament t failed") })
        #expect(harness.logs(.error).isEmpty)
    }

    /// The detail says nothing of who is in the chat, so a lost answer cannot be read off it: it is reported, and
    /// the repeat is safe, the backend answering a removal that landed as done.
    @Test func aRemovalWhoseAnswerWasLostIsReportedAndSafeToRepeat() async {
        let viewModel = await loaded()
        harness.repository.lostAnswerError = AppError.network

        await viewModel.removeFromRoom(dev)

        #expect(harness.presentedError == .network && viewModel.mayRemoveFromRoom(dev))

        await viewModel.removeFromRoom(dev)

        #expect(harness.repository.roomWrites.count == 2 && !viewModel.mayRemoveFromRoom(dev))
    }

    @Test func somebodyTheChatDoesNotHoldIsSaidInTheChatsOwnWords() async {
        let viewModel = await loaded()
        harness.repository.actionError = AppError.tournamentRoom(.personNotInChat)

        await viewModel.removeFromRoom(dev)

        #expect(harness.presentedError == .tournamentRoom(.personNotInChat))
        let message = ErrorMessageMapper.message(for: .tournamentRoom(.personNotInChat))
        #expect(message.title == "Not in this chat" && message.body == "This person is not in the tournament's chat.")
    }
}
