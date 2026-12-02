import Foundation
import Testing
@testable import lily

@MainActor
struct PeoplePickerTests {
    private let harness = GroupHarness()
    private let chats = FakeGroupChatRepository()
    private let marta = InviteCandidate.fixture(userId: "u-2", displayName: "Marta")
    private let ayse = InviteCandidate.fixture(userId: "u-3", displayName: "Ayşe", via: .event, viaName: "Sunset 5-a-side")
    private let noor = InviteCandidate.fixture(userId: "u-4", displayName: "Noor")

    private func makePicker(limit: Int = 2) -> PeoplePicker {
        let chats = chats
        return PeoplePicker(limit: limit, purpose: "group chat c", errorCenter: harness.errorCenter, logger: harness.logger) {
            try await chats.candidates(chatID: nil)
        }
    }

    @Test func loadListsThePeopleAndTheStatesAroundThem() async {
        chats.candidatesResult = .success([marta, ayse, noor])
        let picker = makePicker()
        #expect(picker.content == .loading && !picker.showsSearch)

        await picker.load()

        #expect(picker.content == .people && picker.showsSearch && picker.visible == [marta, ayse, noor])
        picker.query = " ays "
        #expect(picker.visible == [ayse], "case and diacritics aside")
        picker.query = "zz"
        #expect(picker.content == .noMatches)
        chats.candidatesResult = .success([])
        let empty = makePicker()
        await empty.load()
        #expect(empty.content == .nobody)
    }

    @Test func aFailedLoadShowsTheFailedStateAndThePopupAndARetryRecovers() async {
        chats.candidatesResult = .failure(.groupChatPeopleUnavailable)
        let picker = makePicker()

        await picker.load()
        #expect(picker.content == .failed && harness.presentedError == .groupChatPeopleUnavailable)
        #expect(harness.logs(.error).count == 1 && harness.logs(.error).first?.contains("group chat c") == true)

        chats.candidatesResult = .success([marta])
        await picker.load()
        #expect(picker.content == .people && !picker.loadFailed)
    }

    @Test func aTapPicksAndLetsGoUpToTheLimit() async {
        chats.candidatesResult = .success([marta, ayse, noor])
        let picker = makePicker(limit: 2)
        await picker.load()

        picker.toggle(noor)
        picker.toggle(marta)
        #expect(picker.pickedIDs == ["u-4", "u-2"] && picker.isFull, "in the order they were picked")
        #expect(picker.isPicked(marta) && !picker.canToggle(ayse) && picker.canToggle(marta))

        picker.toggle(ayse)
        #expect(picker.pickedIDs == ["u-4", "u-2"], "a pick beyond the limit is dropped")
        picker.toggle(noor)
        #expect(picker.pickedIDs == ["u-2"] && picker.canToggle(ayse))
    }

    @Test func aPickTheFreshListNoLongerNamesIsLetGo() async {
        chats.candidatesResult = .success([marta, ayse])
        let picker = makePicker()
        await picker.load()
        picker.toggle(marta)
        picker.toggle(ayse)

        chats.candidatesResult = .success([ayse, noor])
        await picker.load()

        #expect(picker.pickedIDs == ["u-3"])
    }

    /// The chat's room shrank under the sheet: the latest picks beyond it are let go.
    @Test func aSmallerLimitLetsTheLatestPicksGo() async {
        chats.candidatesResult = .success([marta, ayse, noor])
        let picker = makePicker(limit: 3)
        await picker.load()
        [marta, ayse, noor].forEach(picker.toggle)

        picker.limit(to: 1)

        #expect(picker.pickedIDs == ["u-2"] && picker.isFull && !picker.canToggle(ayse))
    }

    @Test func aSecondLoadWhileOneIsOutIsDroppedAndACancellationStaysQuiet() async {
        chats.candidatesResult = .success([marta])
        chats.holdsRequests = true
        let picker = makePicker()

        let first = Task { await picker.load() }
        await settle(until: { picker.isLoading })
        await picker.load()
        chats.releaseRequests()
        await first.value
        #expect(chats.candidateRequests.count == 1)

        chats.thrownError = CancellationError()
        await picker.load()
        #expect(harness.presentedError == nil && picker.content == .people)
    }
}
