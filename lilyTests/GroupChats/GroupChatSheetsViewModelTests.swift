import Foundation
import Testing
@testable import lily

/// The two sheets of a chat's info screen: adding people and renaming.
@MainActor
struct GroupChatSheetsViewModelTests {
    private let harness = GroupHarness()
    private let chats = FakeGroupChatRepository()
    private let chat = SportGroup.groupChatFixture(id: "c", memberCount: 4, role: .owner)
    private let marta = InviteCandidate.fixture(userId: "u-2", displayName: "Marta")
    private let ayse = InviteCandidate.fixture(userId: "u-3", displayName: "Ayşe")

    private func makeAddViewModel(for chat: SportGroup? = nil) -> AddGroupChatPeopleViewModel {
        AddGroupChatPeopleViewModel(chat: chat ?? self.chat,
                                    repository: chats,
                                    groups: harness.repository,
                                    errorCenter: harness.errorCenter,
                                    logger: harness.logger,
                                    tryAgainDelay: .zero,
                                    onChange: harness.sink.record)
    }

    /// An add sheet that loaded Marta and Ayşe and picked Marta.
    private func addSheetWithMartaPicked() async -> AddGroupChatPeopleViewModel {
        chats.candidatesResult = .success([marta, ayse])
        let viewModel = makeAddViewModel()
        await viewModel.prepare()
        viewModel.picker.toggle(marta)
        return viewModel
    }

    private func makeRenameViewModel() -> RenameGroupChatViewModel {
        RenameGroupChatViewModel(chat: chat,
                                 repository: chats,
                                 errorCenter: harness.errorCenter,
                                 logger: harness.logger,
                                 tryAgainDelay: .zero,
                                 onChange: harness.sink.record)
    }

    @Test func addLoadsTheChatsCandidatesAndTakesAsManyAsFit() async {
        chats.candidatesResult = .success([marta, ayse])
        let viewModel = makeAddViewModel()

        await viewModel.prepare()

        #expect(chats.candidateRequests == ["c"] && viewModel.picker.limit == 46 && !viewModel.canSubmit)
        #expect(makeAddViewModel(for: .groupChatFixture(memberCount: 49)).picker.limit == 1)
        #expect(makeAddViewModel(for: .groupChatFixture(memberCount: 50)).picker.limit == 0)
    }

    @Test func addSendsThePickedPeopleOnceAndHandsTheChatOn() async throws {
        chats.candidatesResult = .success([marta, ayse])
        let grown = SportGroup.groupChatFixture(id: "c", memberCount: 6, role: .owner)
        chats.addResult = .success(grown)
        let viewModel = makeAddViewModel()
        await viewModel.prepare()
        viewModel.picker.toggle(ayse)
        viewModel.picker.toggle(marta)

        await viewModel.submit()

        #expect(chats.additions == [.init(chatID: "c", userIDs: ["u-3", "u-2"])])
        #expect(viewModel.isDone && harness.changed == [grown] && harness.presentedError == nil)
        let line = try #require(harness.logs(.info).last)
        #expect(line.contains("Group chat c took") && !line.contains("Marta") && !line.contains("Friday"))

        #expect(!viewModel.canSubmit, "the sheet is closing")
        await viewModel.submit()
        #expect(chats.additions.count == 1)
    }

    @Test func aSecondTapWhileTheAddIsOutIsDroppedAndALostRaceIsRepeatedOnce() async {
        let viewModel = await addSheetWithMartaPicked()
        chats.holdsRequests = true
        let first = Task { await viewModel.submit() }
        await settle(until: { viewModel.isSubmitting && chats.isHolding })
        await viewModel.submit()
        chats.releaseRequests()
        await first.value
        #expect(chats.additions.count == 1 && viewModel.isDone)

        let raced = await addSheetWithMartaPicked()
        chats.addResult = .failure(.tryAgain)
        await raced.submit()
        #expect(chats.additions.count == 3 && harness.presentedError == .tryAgain, "one repeat, then the popup")
    }

    /// The chat filled up under the sheet: the popup says so as an expected state, and the sheet takes the room
    /// that is left and the people as they are now.
    @Test func aFullChatReachesThePopupAndTheSheetCatchesUp() async {
        let viewModel = await addSheetWithMartaPicked()
        viewModel.picker.toggle(ayse)
        chats.addResult = .failure(.groupChatFull)
        harness.repository.result = .success([.groupChatFixture(id: "c", memberCount: 49, role: .owner)])

        await viewModel.submit()

        #expect(harness.presentedError == .groupChatFull && !viewModel.isDone)
        #expect(harness.logs(.warning).count == 1 && harness.logs(.error).isEmpty)
        #expect(viewModel.picker.limit == 1 && viewModel.picker.pickedIDs == ["u-2"], "what no longer fits is let go")
        #expect(harness.changed.map(\.memberCount) == [49] && chats.candidateRequests.count == 2)
    }

    @Test func anUnknownPersonReloadsThePeople() async {
        let viewModel = await addSheetWithMartaPicked()
        chats.addResult = .failure(.overtaken(.personOutOfReach))
        chats.candidatesResult = .success([ayse])
        harness.repository.result = .success([chat])

        await viewModel.submit()

        #expect(harness.presentedError == .overtaken(.personOutOfReach))
        #expect(viewModel.picker.pickedIDs.isEmpty && !viewModel.canSubmit)
    }

    /// The backend commits before it answers: the roster says whether the people are in.
    @Test(arguments: [AppError.network, .groupChatUpdateFailed])
    func aLostAnswerWhoseAddLandedClosesTheSheetWithoutAPopup(error: AppError) async {
        let viewModel = await addSheetWithMartaPicked()
        chats.addResult = .failure(error)
        let grown = SportGroup.groupChatFixture(id: "c", memberCount: 5, role: .owner)
        harness.repository.result = .success([grown])
        harness.repository.members = [.fixture(userId: "u-2"), .fixture(userId: "u-9")]

        await viewModel.submit()

        #expect(viewModel.isDone && harness.presentedError == nil && harness.changed == [grown])
        #expect(harness.logs(.info).contains { $0.contains("landed despite") })
    }

    @Test func aLostAnswerWhoseAddDidNotLandKeepsThePopupAndTheSheet() async {
        let viewModel = await addSheetWithMartaPicked()
        chats.addResult = .failure(.network)
        harness.repository.result = .success([chat])
        harness.repository.members = [.fixture(userId: "u-9")]

        await viewModel.submit()

        #expect(!viewModel.isDone && harness.presentedError == .network && viewModel.canSubmit)
    }

    @Test func aDismissedAddSheetStaysQuiet() async {
        let viewModel = await addSheetWithMartaPicked()
        chats.thrownError = CancellationError()

        await viewModel.submit()

        #expect(harness.presentedError == nil && !viewModel.isDone && harness.changed.isEmpty)
    }

    @Test func renameSavesAValidNameThatDiffers() async {
        let viewModel = makeRenameViewModel()
        #expect(viewModel.name == "Friday padel" && !viewModel.canSubmit, "nothing changed yet")

        viewModel.name = "Friday padel "
        #expect(!viewModel.hasChanges)
        viewModel.name = "Fr"
        #expect(viewModel.issues == [.nameTooShort] && !viewModel.canSubmit)
        viewModel.name = " Saturday padel "
        #expect(viewModel.canSubmit)

        await viewModel.submit()

        #expect(chats.renames == [.init(id: "c", name: "Saturday padel")])
        #expect(viewModel.isDone && harness.changed.map(\.name) == ["Saturday padel"])
        #expect(!viewModel.canSubmit, "the sheet is closing")
    }

    /// The name is read once, so text typed while the request is out is not what a repeat sends.
    @Test func aRenameSendsTheNameItWasSubmittedWith() async {
        let viewModel = makeRenameViewModel()
        viewModel.name = "Saturday padel"
        chats.holdsRequests = true

        let submit = Task { await viewModel.submit() }
        await settle(until: { chats.isHolding })
        viewModel.name = "Sunday padel"
        await viewModel.submit()
        chats.releaseRequests()
        await submit.value

        #expect(chats.renames == [.init(id: "c", name: "Saturday padel")])
    }

    @Test func aRefusedRenameReachesThePopupAndTheSheetStays() async {
        chats.renameResult = .failure(.contentRejected)
        let viewModel = makeRenameViewModel()
        viewModel.name = "Saturday padel"

        await viewModel.submit()

        #expect(harness.presentedError == .contentRejected && !viewModel.isDone && harness.changed.isEmpty)
    }
}
