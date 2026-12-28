import Foundation
import Testing
@testable import lily

/// A chat found under the draft's id that an earlier attempt of this sheet may have made with other details.
extension NewGroupChatViewModelTests {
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
        chats.addResult = .failure(.overtaken(.personOutOfReach))
        chats.candidatesResult = .success([marta, ayse, noor])

        await viewModel.submit()
        #expect(!viewModel.isDone && harness.presentedError == .overtaken(.personOutOfReach) && opened.values.isEmpty)
        #expect(harness.store.groups.map(\.id) == [clientID], "Chats lists the chat that exists")
        #expect(chats.candidateRequests.count == 2, "the people are read again")

        chats.addResult = .success(.groupChatFixture(id: clientID, memberCount: 4, role: .owner))
        await viewModel.submit()
        #expect(viewModel.isDone && chats.additions.count == 2)
    }
}
