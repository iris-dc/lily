import Foundation
import Testing
@testable import lily

@MainActor
struct NewGroupChatViewModelTests {
    let harness = GroupHarness()
    let chats = FakeGroupChatRepository()
    let opened = Recorded<SportGroup>()
    let clientID = "3f2504e0-4f89-11d3-9a0c-0305e82c3301"
    let marta = InviteCandidate.fixture(userId: "u-2", displayName: "Marta")
    let ayse = InviteCandidate.fixture(userId: "u-3", displayName: "Ayşe")
    let noor = InviteCandidate.fixture(userId: "u-4", displayName: "Noor")

    let started = Recorded<SportGroup>()

    private func makeViewModel() -> NewGroupChatViewModel {
        NewGroupChatViewModel(repository: chats,
                              groups: harness.repository,
                              identity: harness.identity,
                              store: harness.store,
                              errorCenter: harness.errorCenter,
                              logger: harness.logger,
                              clientID: clientID,
                              tryAgainDelay: .zero,
                              startRoom: started.record,
                              onCreated: opened.record)
    }

    /// A sheet that loaded its people, with a name typed and the first `picks` picked.
    func filledSheet(name: String = "Friday padel", picks: Int = 2) async -> NewGroupChatViewModel {
        chats.candidatesResult = .success([marta, ayse, noor])
        let viewModel = makeViewModel()
        await viewModel.prepare()
        viewModel.name = name
        [marta, ayse, noor].prefix(picks).forEach(viewModel.picker.toggle)
        return viewModel
    }

    /// The line under the name says what is missing, the people before the name, and a name typed wrong first.
    @Test func theDraftGoesOnceItHasANameAndTwoPeople() async {
        let viewModel = await filledSheet(name: "", picks: 0)
        #expect(!viewModel.canSubmit && viewModel.status == .needsPeople)
        #expect(viewModel.picker.limit == 49 && chats.candidateRequests == [nil])

        viewModel.name = "Fr"
        #expect(viewModel.status == .nameIssue(.nameTooShort) && !viewModel.canSubmit)
        viewModel.name = ""
        viewModel.picker.toggle(marta)
        #expect(viewModel.status == .needsPeople)
        viewModel.picker.toggle(ayse)
        #expect(viewModel.status == .needsName && !viewModel.canSubmit, "two people and no name yet")
        viewModel.name = "Friday padel"
        #expect(viewModel.status == .picked(2) && viewModel.canSubmit && viewModel.issues.isEmpty)
    }

    @Test func submitCreatesTheChatPutsItInMineAndHandsItOn() async throws {
        let viewModel = await filledSheet(name: " Friday padel ")

        await viewModel.submit()

        let draft = try #require(chats.createdDrafts.first)
        #expect(draft.clientId == clientID && draft.trimmedName == "Friday padel" && draft.memberIDs == ["u-2", "u-3"])
        let created = try #require(viewModel.createdChat)
        #expect(viewModel.isDone && !viewModel.isSubmitting && created.id == clientID && created.role == .owner)
        #expect(harness.store.groups.map(\.id) == [clientID] && opened.values == [created])
        #expect(started.values == [created], "a chat the create answered starts with an empty room")
        #expect(harness.presentedError == nil && chats.renames.isEmpty && chats.additions.isEmpty)
        #expect(harness.repository.rosterRequests.isEmpty, "a first attempt's chat can only be this draft's")
        let line = try #require(harness.logs(.info).first { $0.contains("created") })
        #expect(line.contains(clientID) && !line.contains("Friday padel"))
    }

    @Test func anInvalidDraftASecondTapAndATapAfterTheAnswerSendNothingMore() async {
        let invalid = await filledSheet(picks: 1)
        await invalid.submit()
        #expect(chats.createdDrafts.isEmpty)

        let viewModel = await filledSheet()
        chats.holdsRequests = true
        let first = Task { await viewModel.submit() }
        await settle(until: { viewModel.isSubmitting && chats.isHolding })
        #expect(!viewModel.canSubmit)
        await viewModel.submit()
        chats.releaseRequests()
        await first.value
        #expect(chats.createdDrafts.count == 1 && viewModel.isDone)

        #expect(!viewModel.canSubmit, "the sheet is closing")
        await viewModel.submit()
        #expect(chats.createdDrafts.count == 1 && opened.values.count == 1)
    }

    @Test func aRefusalReachesThePopupAndTheSheetStays() async {
        chats.createResult = .failure(.groupChatLimit)
        let viewModel = await filledSheet()

        await viewModel.submit()

        #expect(harness.presentedError == .groupChatLimit && !viewModel.isDone && viewModel.canSubmit)
        #expect(harness.store.groups.isEmpty && opened.values.isEmpty)
        #expect(harness.repository.fetchedGroupIDs.isEmpty, "a refusal leaves nothing to look up")
    }

    @Test func aLostRaceIsRepeatedOnce() async {
        chats.transientCreateErrors = [.tryAgain]
        let viewModel = await filledSheet()

        await viewModel.submit()

        #expect(chats.createdDrafts.count == 2 && viewModel.isDone && harness.presentedError == nil)
    }

    /// The backend commits before it answers: a lost answer is settled by reading the chat back under the draft's id.
    @Test(arguments: [AppError.network, .groupChatCreationFailed])
    func aLostAnswerWhoseChatLandedOpensItWithoutAPopup(error: AppError) async {
        let landed = SportGroup.groupChatFixture(id: clientID, memberCount: 3, role: .owner)
        harness.repository.result = .success([landed])
        chats.createResult = .failure(error)
        let viewModel = await filledSheet()

        await viewModel.submit()

        #expect(harness.repository.fetchedGroupIDs == [clientID])
        #expect(viewModel.createdChat == landed && opened.values == [landed] && harness.presentedError == nil)
        #expect(harness.repository.rosterRequests.isEmpty && chats.renames.isEmpty, "the same draft needs no aligning")
        #expect(started.values.isEmpty, "a chat found later may hold messages already")
    }

    /// After an attempt whose outcome stayed unknown, a create that answers may be that attempt's chat replayed:
    /// somebody may have written in it since, so its room is loaded like any other.
    @Test func aCreateAnsweredAfterAnUnknownOutcomeStartsNoEmptyRoom() async {
        chats.createResult = .failure(.network)
        let viewModel = await filledSheet()
        await viewModel.submit()
        #expect(harness.presentedError == .network && !viewModel.isDone)

        let created = SportGroup.groupChatFixture(id: clientID, memberCount: 3, role: .owner)
        chats.createResult = .success(created)
        await viewModel.submit()

        #expect(viewModel.isDone && opened.values == [created])
        #expect(started.values.isEmpty)
    }

    @Test func aLostAnswerWhoseChatDidNotLandOrIsSomeoneElsesKeepsThePopup() async {
        chats.createResult = .failure(.network)
        let viewModel = await filledSheet()
        await viewModel.submit()
        #expect(harness.presentedError == .network && !viewModel.isDone, "nothing under the id")

        harness.repository.result = .success([.groupChatFixture(id: clientID, role: .member)])
        chats.createResult = .failure(.groupChatCreationFailed)
        await viewModel.submit()
        #expect(harness.presentedError == .groupChatCreationFailed && !viewModel.isDone && opened.values.isEmpty)
    }

    /// A pick the backend does not know is let go by a fresh list that no longer names them.
    @Test func anUnknownPersonReloadsThePeople() async {
        chats.createResult = .failure(.overtaken(.personOutOfReach))
        let viewModel = await filledSheet(picks: 3)
        chats.candidatesResult = .success([marta, ayse])

        await viewModel.submit()

        #expect(harness.presentedError == .overtaken(.personOutOfReach) && chats.candidateRequests.count == 2)
        #expect(viewModel.picker.pickedIDs == ["u-2", "u-3"] && viewModel.canSubmit)
    }

    @Test func anAnswerForAPreviousCallerIsDropped() async {
        let viewModel = await filledSheet()
        chats.holdsRequests = true

        let submit = Task { await viewModel.submit() }
        await settle(until: { chats.isHolding })
        harness.identity.currentUserID = "someone-else"
        chats.releaseRequests()
        await submit.value

        #expect(!viewModel.isDone && harness.store.groups.isEmpty && opened.values.isEmpty)
    }

    @Test func aDismissedSheetStaysQuiet() async {
        let viewModel = await filledSheet()
        chats.thrownError = CancellationError()

        await viewModel.submit()

        #expect(chats.createdDrafts.count == 1 && harness.repository.fetchedGroupIDs.isEmpty)
        #expect(harness.presentedError == nil && !viewModel.isDone)
    }
}
