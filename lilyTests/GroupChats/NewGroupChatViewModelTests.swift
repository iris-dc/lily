import Foundation
import Testing
@testable import lily

@MainActor
struct NewGroupChatViewModelTests {
    private let harness = GroupHarness()
    private let chats = FakeGroupChatRepository()
    private let opened = Recorded<SportGroup>()
    private let clientID = "3f2504e0-4f89-11d3-9a0c-0305e82c3301"
    private let marta = InviteCandidate.fixture(userId: "u-2", displayName: "Marta")
    private let ayse = InviteCandidate.fixture(userId: "u-3", displayName: "Ayşe")
    private let noor = InviteCandidate.fixture(userId: "u-4", displayName: "Noor")

    private func makeViewModel() -> NewGroupChatViewModel {
        NewGroupChatViewModel(repository: chats,
                              groups: harness.repository,
                              identity: harness.identity,
                              store: harness.store,
                              errorCenter: harness.errorCenter,
                              logger: harness.logger,
                              clientID: clientID,
                              tryAgainDelay: .zero,
                              onCreated: opened.record)
    }

    /// A sheet that loaded its people, with a name typed and the first `picks` picked.
    private func filledSheet(name: String = "Friday padel", picks: Int = 2) async -> NewGroupChatViewModel {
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

    /// An attempt with Marta and Ayşe landed and its answer was lost; the draft then swapped Ayşe for Noor under
    /// another name. The stored chat is brought in line before it opens: renamed, Ayşe removed, Noor added. Someone
    /// another member put in meanwhile is not the draft's to remove.
    @Test func aDraftChangedAfterAnUnknownOutcomeIsBroughtInLineWithTheStoredChat() async throws {
        chats.createResult = .failure(.network)
        let viewModel = await filledSheet()
        await viewModel.submit()
        #expect(harness.presentedError == .network && !viewModel.isDone)

        let stored = SportGroup.groupChatFixture(id: clientID, memberCount: 3, role: .owner)
        harness.repository.result = .success([stored])
        harness.repository.members = [.fixture(userId: TestFixtures.user.id, role: .owner), .fixture(userId: "u-2"),
                                      .fixture(userId: "u-3"), .fixture(userId: "u-9")]
        chats.createResult = .failure(.createIdReused)
        chats.addResult = .success(.groupChatFixture(id: clientID, memberCount: 4, role: .owner))
        viewModel.name = "Saturday padel"
        viewModel.picker.toggle(ayse)
        viewModel.picker.toggle(noor)

        await viewModel.submit()

        #expect(chats.renames == [.init(id: clientID, name: "Saturday padel")])
        #expect(chats.additions == [.init(chatID: clientID, userIDs: ["u-4"])], "Marta is in already")
        #expect(harness.repository.removals.map(\.userID) == ["u-3"], "neither the creator nor Marta's guest goes")
        #expect(viewModel.isDone && opened.values.count == 1 && harness.store.groups.map(\.id) == [clientID])
        #expect(harness.logs(.info).contains { $0.contains("brought in line with its draft") })
    }

    /// The same when the later attempt never reached the backend and the lookup finds the earlier attempt's chat.
    @Test func aChangedDraftIsAlignedWithAChatTheLookupFinds() async {
        chats.createResult = .failure(.network)
        let viewModel = await filledSheet()
        await viewModel.submit()

        harness.repository.result = .success([.groupChatFixture(id: clientID, memberCount: 3, role: .owner)])
        harness.repository.members = [.fixture(userId: "u-2"), .fixture(userId: "u-3")]
        viewModel.picker.toggle(ayse)
        viewModel.picker.toggle(noor)

        await viewModel.submit()

        #expect(chats.additions == [.init(chatID: clientID, userIDs: ["u-4"])])
        #expect(harness.repository.removals.map(\.userID) == ["u-3"] && chats.renames.isEmpty)
        #expect(viewModel.isDone)
    }

    /// Only an attempt that may have landed can leave another chat behind: after a plain refusal, or once the create
    /// itself answers, the chat is the draft's and nothing is read or changed.
    @Test func aChatTheCreateAnswersNeedsNoAligning() async {
        chats.createResult = .failure(.contentRejected)
        let viewModel = await filledSheet()
        await viewModel.submit()
        #expect(harness.presentedError == .contentRejected && !viewModel.isDone)

        chats.createResult = .failure(.network)
        viewModel.name = "Saturday padel"
        await viewModel.submit()
        #expect(!viewModel.isDone, "nothing under the id")

        chats.createResult = nil
        viewModel.picker.toggle(noor)
        await viewModel.submit()

        #expect(viewModel.isDone && opened.values.count == 1)
        #expect(harness.repository.rosterRequests.isEmpty && chats.renames.isEmpty && chats.additions.isEmpty)
        #expect(harness.repository.removals.isEmpty)
    }

    /// The chat exists whatever the sheet does next, so Chats lists it as it stands; a person the backend no longer
    /// knows is let go by a fresh list here too.
    @Test func aFailedAligningKeepsTheSheetAndTheNextSubmitAlignsAgain() async {
        chats.createResult = .failure(.network)
        let viewModel = await filledSheet()
        await viewModel.submit()
        harness.repository.result = .success([.groupChatFixture(id: clientID, memberCount: 3, role: .owner)])
        harness.repository.members = [.fixture(userId: "u-2"), .fixture(userId: "u-3")]
        viewModel.picker.toggle(ayse)
        viewModel.picker.toggle(noor)
        chats.addResult = .failure(.userNotFound)
        chats.candidatesResult = .success([marta, ayse, noor])

        await viewModel.submit()
        #expect(!viewModel.isDone && harness.presentedError == .userNotFound && opened.values.isEmpty)
        #expect(harness.store.groups.map(\.id) == [clientID], "Chats lists the chat that exists")
        #expect(chats.candidateRequests.count == 2, "the people are read again")

        chats.addResult = .success(.groupChatFixture(id: clientID, memberCount: 4, role: .owner))
        await viewModel.submit()
        #expect(viewModel.isDone && chats.additions.count == 2)
    }

    /// A pick the backend does not know is let go by a fresh list that no longer names them.
    @Test func anUnknownPersonReloadsThePeople() async {
        chats.createResult = .failure(.userNotFound)
        let viewModel = await filledSheet(picks: 3)
        chats.candidatesResult = .success([marta, ayse])

        await viewModel.submit()

        #expect(harness.presentedError == .userNotFound && chats.candidateRequests.count == 2)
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
