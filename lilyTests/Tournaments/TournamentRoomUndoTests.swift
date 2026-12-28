import Foundation
import Testing
@testable import lily

/// The organiser's way back for a player they took out of the chat of a tournament past registration: whose
/// removals the detail reads, whom the undo is offered for, what it sends, and what a refusal, a lost answer or a
/// list that could not be read leave on screen.
@MainActor
struct TournamentRoomUndoTests {
    private typealias RoomWrite = FakeTournamentRepository.RoomWrite

    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Kickers Cup")
    private let me = TestFixtures.user.id
    private let marta = EntryMember(userId: "seed-marta", displayName: "Marta")
    private let dev = EntryMember(userId: "u-2", displayName: "Dev")
    private let devOut = RoomRemoval(userId: "u-2", displayName: "Dev", leftAt: FakeTournamentRepository.removalMoment)

    /// A detail of a team tournament, loaded; the caller organises it unless told otherwise.
    private func loaded(_ status: TournamentStatus = .inProgress,
                        organizer: String? = nil,
                        removed: [RoomRemoval] = []) async -> TournamentDetailViewModel {
        harness.repository.removals = removed
        let team = TournamentEntry.fixture(id: "e1", name: "Görli Giants", captainUserId: marta.userId, members: [marta, dev])
        let tournament = Tournament.fixture(status: status, teamSize: 5, entryCount: 1, organizerUserId: organizer ?? me)
        return await harness.loadedDetailViewModel(tournament, entries: [team], for: destination)
    }

    @Test func theOrganisersRemovalsAreReadWithTheDetailAndDecideWhatARowOffers() async {
        let viewModel = await loaded(removed: [devOut])

        #expect(harness.repository.removalListReads == 1 && viewModel.roomRemovals == [devOut])
        #expect(viewModel.removalToLetBack(dev) == devOut && !viewModel.mayRemoveFromRoom(dev), "the way back, no second removal")
        #expect(viewModel.removalToLetBack(marta) == nil && viewModel.mayRemoveFromRoom(marta))
        #expect(!viewModel.roomRemovalsUnavailable && harness.presentedError == nil)
    }

    @Test func nobodyButTheOrganiserOfAStartedTournamentIsAnsweredTheList() async {
        let outsider = await loaded(organizer: "seed-noor", removed: [devOut])
        #expect(harness.repository.removalListReads == 0 && outsider.roomRemovals == nil)
        #expect(outsider.removalToLetBack(dev) == nil)
        await outsider.letBackIntoRoom(devOut)
        #expect(harness.repository.roomWrites.isEmpty)

        let registration = await loaded(.registration)
        #expect(harness.repository.removalListReads == 0 && registration.roomRemovals == nil)
    }

    @Test func lettingAPlayerBackSendsTheUndoAndOffersTheRemovalAgain() async {
        let viewModel = await loaded(removed: [devOut])

        await viewModel.letBackIntoRoom(devOut)

        #expect(harness.repository.roomWrites == [RoomWrite(kind: .allowBack, id: "t", userID: "u-2")])
        #expect(viewModel.roomRemovals?.isEmpty == true && viewModel.removalToLetBack(dev) == nil)
        #expect(viewModel.mayRemoveFromRoom(dev), "out by a departure of their own now, as the backend holds it")
        #expect(harness.logger.count(in: .tournaments, at: .info, mentioning: "Tournament t", "u-2 may come back") == 1)
        #expect(harness.presentedError == nil && harness.rooms.endedRoomIDs.isEmpty)
        #expect(harness.repository.fetchedIDs.count == 1 && harness.repository.removalListReads == 1, "nothing is read again")

        await viewModel.letBackIntoRoom(devOut)
        #expect(harness.repository.roomWrites.count == 1, "nothing is sent for a removal that no longer stands")
    }

    /// A removal made on this screen stands at once, and the backend's list, read after it, is what stays.
    @Test func aRemovalMadeHereIsListedAtOnceAlsoWhenTheListCannotBeRead() async {
        let viewModel = await loaded()
        harness.repository.removalsError = AppError.network

        await viewModel.removeFromRoom(dev)

        #expect(viewModel.roomRemovals?.map(\.userId) == ["u-2"] && !viewModel.roomRemovalsUnavailable)
        #expect(viewModel.removalToLetBack(dev)?.displayName == "Dev" && harness.presentedError == nil)

        harness.repository.removalsError = nil
        await viewModel.readRoomRemovals()
        #expect(viewModel.roomRemovals == [devOut], "the backend's own row replaces the screen's")
    }

    /// A stale list: an operator took the removal over meanwhile, so it is not the organiser's to take back. The
    /// fresh detail and list are shown before the popup, and the row offers the undo no more.
    @Test func aRefusedUndoShowsTheFreshDetailAndListBeforeItsPopup() async {
        let viewModel = await loaded(removed: [devOut])
        harness.repository.removals = []
        harness.repository.actionError = AppError.tournamentRoom(.removalNotOrganizers)

        await viewModel.letBackIntoRoom(devOut)

        #expect(harness.presentedError == .tournamentRoom(.removalNotOrganizers))
        #expect(harness.repository.fetchedIDs.count == 2 && harness.repository.removalListReads == 2, "one read-back of each")
        #expect(viewModel.roomRemovals?.isEmpty == true && viewModel.removalToLetBack(dev) == nil)
        #expect(harness.logs(.warning).contains { $0.contains("Let back into chat for tournament t failed") })
        #expect(harness.logs(.error).isEmpty, "a refusal a stale list earned is no fault")
        let message = ErrorMessageMapper.message(for: .tournamentRoom(.removalNotOrganizers))
        #expect(message.title == "You can't let them back")
        #expect(message.body == "Only a removal you made yourself can be taken back.")
    }

    /// The backend commits before it answers: the list no longer names the player, so the undo landed and
    /// nothing is reported.
    @Test func anUndoWhoseAnswerWasLostIsReadOffTheList() async {
        let viewModel = await loaded(removed: [devOut])
        harness.repository.lostAnswerError = AppError.network

        await viewModel.letBackIntoRoom(devOut)

        #expect(harness.presentedError == nil && viewModel.roomRemovals?.isEmpty == true)
        #expect(harness.logs(.info).contains { $0.contains("Let back into chat for tournament t landed despite") })
    }

    /// A request that never arrived: the list still names the player, the failure is shown and the undo stays.
    @Test func anUndoThatDidNotLandIsReportedAndStaysOnOffer() async {
        let viewModel = await loaded(removed: [devOut])
        harness.repository.actionError = AppError.network

        await viewModel.letBackIntoRoom(devOut)

        #expect(harness.presentedError == .network && viewModel.removalToLetBack(dev) == devOut)
        #expect(harness.repository.removalListReads == 2, "the list was read back and still names them")
    }

    /// The detail is not the list's to fail: a list that could not be read is said on its own page, logged once,
    /// and asked for again there.
    @Test func aListThatCouldNotBeReadIsNoPopupAndIsAskedAgain() async {
        harness.repository.removalsError = AppError.network
        let viewModel = await loaded()

        #expect(viewModel.detail != nil && viewModel.roomRemovals == nil && viewModel.roomRemovalsUnavailable)
        #expect(harness.presentedError == nil)
        #expect(harness.logger.count(in: .tournaments, at: .warning, mentioning: "Could not list the removals") == 1)
        #expect(viewModel.mayRemoveFromRoom(dev), "nothing says they are out")

        harness.repository.removalsError = nil
        await viewModel.readRoomRemovals()
        #expect(viewModel.roomRemovals?.isEmpty == true && !viewModel.roomRemovalsUnavailable)
    }

    /// Every screen that asks one of the chat's questions hands the answer to the same place.
    @Test func theChatsQuestionsAreAnsweredInOnePlace() async {
        let viewModel = await loaded(removed: [devOut])

        await viewModel.confirmRoom(.letBackIntoRoom(devOut))
        await viewModel.confirmRoom(.removeFromRoom(marta))
        await viewModel.confirmRoom(.cancel)

        #expect(harness.repository.roomWrites.map(\.kind) == [.allowBack, .remove])
        #expect(harness.repository.cancelledIDs.isEmpty, "the detail's own questions are not the chat's")
    }
}

/// The removals as values: their order, their row's line, and what a screen's own removal and undo make of the list.
struct RoomRemovalTests {
    private let early = Date(timeIntervalSince1970: 1_799_000_000)
    private var late: Date { early.addingTimeInterval(3_600) }

    @Test func theLatestComesFirstAndTheSameMomentGoesByThePersonsId() {
        let removals = [RoomRemoval(userId: "b", displayName: "B", leftAt: early),
                        RoomRemoval(userId: "c", displayName: "C", leftAt: late),
                        RoomRemoval(userId: "a", displayName: "A", leftAt: early)]
        #expect(removals.latestFirst.map(\.userId) == ["c", "a", "b"])
    }

    @Test func aRowSaysWhenThePersonWentOut() {
        let removal = RoomRemoval(userId: "a", displayName: "A", leftAt: early)
        let style = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: Locale(identifier: "en_GB"))
        #expect(removal.caption(formattingDatesWith: style) == "Removed \(early.formatted(style))")
    }

    @Test func aScreensOwnRemovalJoinsTheListOnceAndAnUndoLeavesIt() {
        var room = TournamentRoomState()
        let dev = EntryMember(userId: "u-2", displayName: "Dev")
        #expect(room.removals == nil && room.removal(of: "u-2") == nil)

        room.noteRemoved(dev, at: late)
        room.noteRemoved(dev, at: early)
        #expect(room.removals == [RoomRemoval(userId: "u-2", displayName: "Dev", leftAt: late)], "the first moment stands")

        room.removalsUnavailable = true
        room.note(removals: [RoomRemoval(userId: "u-2", displayName: "Dev K.", leftAt: early)])
        #expect(room.removal(of: "u-2")?.displayName == "Dev K." && !room.removalsUnavailable, "the backend's row is the truth")

        room.noteLetBack("u-2")
        #expect(room.removals?.isEmpty == true)
    }

    /// The wire: `{"items": [...]}`, ISO-8601 instants, never paged; a row the app cannot read is left out.
    @Test func theListDecodesRowByRow() throws {
        let json = """
        {"items":[{"userId":"u-2","displayName":"Dev","leftAt":"2026-12-27T10:00:00Z"},{"userId":"u-3"}]}
        """
        let page = try ContractSamples.decode(Page<RoomRemoval>.self, from: json)
        #expect(page.items.map(\.userId) == ["u-2"] && page.nextCursor == nil)
        #expect(page.items.first?.leftAt == ISO8601DateFormatter().date(from: "2026-12-27T10:00:00Z"))
        let empty = try ContractSamples.decode(Page<RoomRemoval>.self, from: #"{"items":[]}"#)
        #expect(empty.items.isEmpty)
    }
}
