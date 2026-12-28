import Foundation
import Testing
@testable import lily

@MainActor
struct InvitePeopleViewModelTests {
    private let harness = GroupHarness()
    private let group = SportGroup.fixture(id: "g", role: .owner)
    private let marta = InviteCandidate.fixture(userId: "u-2", displayName: "Marta")
    private let ayse = InviteCandidate.fixture(userId: "u-3", displayName: "Ayşe", via: .event, viaName: "Sunset 5-a-side")
    private let noor = InviteCandidate.fixture(userId: "u-4", displayName: "Noor", isInvited: true)

    /// A view model over the sheet's candidates, opened once.
    private func openSheet(_ candidates: [InviteCandidate]) async -> InvitePeopleViewModel {
        harness.invites.candidatesResult = .success(candidates)
        let viewModel = harness.makeInvitePeopleViewModel(for: group)
        await viewModel.load()
        return viewModel
    }

    @Test func loadListsTheCandidatesAndTheStatesAroundThem() async {
        harness.invites.candidatesResult = .success([marta, ayse])
        let viewModel = harness.makeInvitePeopleViewModel(for: group)
        #expect(viewModel.content == .loading && !viewModel.showsSearch)

        await viewModel.load()

        #expect(viewModel.content == .people && viewModel.showsSearch && viewModel.visible == [marta, ayse])
        #expect(harness.invites.candidateRequests == ["g"] && !viewModel.isLoading)
        #expect(await openSheet([]).content == .nobody)
    }

    @Test func aFailedLoadShowsTheFailedStateAndThePopup() async {
        harness.invites.candidatesResult = .failure(.inviteUnavailable)
        let viewModel = harness.makeInvitePeopleViewModel(for: group)

        await viewModel.load()

        #expect(viewModel.content == .failed && harness.presentedError == .inviteUnavailable)
        #expect(harness.logs(.error).count == 1)
    }

    /// A game withheld while its host is suspended answers a player's read of the candidates as it answers the
    /// cap, and anybody else's as not found: the sheet says so where the list would stand, blames no connection
    /// and raises no popup; a later read that answers brings the list back.
    @Test(arguments: [AppError.eventInviteLimit, .eventNotFound])
    func aGameThatTakesNoInvitesSaysSoInPlaceOfTheList(refusal: AppError) async {
        harness.invites.candidatesResult = .failure(refusal)
        let viewModel = harness.makeInvitePeopleViewModel(for: .event(id: "e1"))

        await viewModel.load()

        #expect(viewModel.content == .closed(ErrorMessageMapper.message(for: refusal)))
        #expect(harness.presentedError == nil && !viewModel.showsSearch && viewModel.candidates.isEmpty)
        let warnings = harness.logger.messages(in: .events, at: .warning)
        #expect(warnings.mentioning("No invites into", "event e1", "\(refusal)").count == 1)
        #expect(harness.logger.messages(in: .events, at: .error).isEmpty)

        harness.invites.candidatesResult = .success([marta])
        await viewModel.load()
        #expect(viewModel.content == .people && viewModel.visible == [marta])
    }

    /// The same answer on the send (the cap reached since the list was read) is a refusal of that invite: the
    /// popup says it and the row stays open.
    @Test func aRefusedSendIntoAGameThatTakesNoMoreInvitesReachesThePopup() async {
        harness.invites.candidatesResult = .success([marta])
        let viewModel = harness.makeInvitePeopleViewModel(for: .event(id: "e1"))
        await viewModel.load()
        harness.invites.inviteResult = .failure(.eventInviteLimit)

        await viewModel.invite(marta)

        #expect(harness.presentedError == .eventInviteLimit && viewModel.content == .people)
        #expect(viewModel.candidates.first?.isInvited == false)
    }

    /// Any other failed read of a game's candidates is a failure still.
    @Test func aGamesOtherRefusalsOfTheReadStayFailures() async {
        harness.invites.candidatesResult = .failure(.cannotInviteToEvent)
        let viewModel = harness.makeInvitePeopleViewModel(for: .event(id: "e1"))

        await viewModel.load()

        #expect(viewModel.content == .failed && harness.presentedError == .cannotInviteToEvent)
    }

    @Test func aSecondLoadWhileOneIsOutIsDropped() async {
        harness.invites.holdsRequests = true
        let viewModel = harness.makeInvitePeopleViewModel(for: group)

        let first = Task { await viewModel.load() }
        await settle(until: { viewModel.isLoading })
        await viewModel.load()
        harness.invites.releaseRequests()
        await first.value

        #expect(harness.invites.candidateRequests == ["g"] && !viewModel.isLoading)
    }

    /// A sheet dismissed mid-load is no failure: nothing is shown or logged and the sheet is left as it was.
    @Test func aCancelledLoadStaysQuiet() async {
        harness.invites.holdsRequests = true
        let viewModel = harness.makeInvitePeopleViewModel(for: group)

        let load = Task { await viewModel.load() }
        await settle(until: { viewModel.isLoading })
        load.cancel()
        harness.invites.releaseRequests()
        await load.value

        #expect(harness.presentedError == nil && harness.logs().isEmpty)
        #expect(viewModel.content == .loading && !viewModel.isLoading)
    }

    @Test func theQueryNarrowsByNameWhateverTheCaseAndKeepsEveryoneWhenBlank() async {
        let viewModel = await openSheet([marta, ayse, noor])

        viewModel.query = "MAR"
        #expect(viewModel.visible == [marta] && viewModel.content == .people)
        viewModel.query = "ays"
        #expect(viewModel.visible == [ayse], "diacritics do not count")
        viewModel.query = "zzz"
        #expect(viewModel.visible.isEmpty && viewModel.content == .noMatches)
        viewModel.query = "  "
        #expect(viewModel.visible.count == 3)
    }

    @Test func invitingFlipsTheRowInPlaceAndLogsIt() async {
        let viewModel = await openSheet([marta, ayse])

        await viewModel.invite(marta)

        #expect(harness.invites.sentInvites == [FakeInviteRepository.SentInviteRequest(groupID: "g", userID: "u-2")])
        #expect(viewModel.candidates.map(\.isInvited) == [true, false] && viewModel.sendingUserIDs.isEmpty)
        #expect(harness.logs(.info).mentioning("sent", "u-2", "group g").count == 1 && harness.presentedError == nil)
    }

    @Test func anInvitedRowAndAStrangerSendNothing() async {
        let viewModel = await openSheet([noor])

        await viewModel.invite(noor)
        await viewModel.invite(marta)

        #expect(harness.invites.sentInvites.isEmpty)
    }

    /// One invite per row at a time: a second tap while the first is out is dropped.
    @Test func aSecondTapWhileTheInviteIsOutIsDropped() async {
        let viewModel = await openSheet([marta])
        harness.invites.holdsRequests = true

        let first = Task { await viewModel.invite(marta) }
        await settle(until: { harness.invites.sentInvites.count == 1 })
        #expect(viewModel.sendingUserIDs == [marta.userId])
        await viewModel.invite(marta)
        harness.invites.releaseRequests()
        await first.value

        #expect(harness.invites.sentInvites.count == 1 && viewModel.candidates.first?.isInvited == true)
    }

    @Test func aLostRaceIsRepeatedOnceAndASecondOneIsShown() async {
        let viewModel = await openSheet([marta, ayse])
        harness.invites.transientInviteErrors = [.tryAgain]

        await viewModel.invite(marta)
        #expect(harness.invites.sentInvites.count == 2 && viewModel.candidates[0].isInvited && harness.presentedError == nil)
        #expect(harness.logs(.info).mentioning("u-2", "lost a race").count == 1)

        harness.invites.transientInviteErrors = [.tryAgain, .tryAgain]
        await viewModel.invite(ayse)
        #expect(harness.invites.sentInvites.count == 4 && !viewModel.candidates[1].isInvited)
        #expect(harness.presentedError == .tryAgain)
    }

    @Test func alreadyAMemberIsReportedAndTheRowStaysOpen() async {
        let viewModel = await openSheet([marta])
        harness.invites.inviteResult = .failure(.alreadyMember)

        await viewModel.invite(marta)

        #expect(harness.presentedError == .alreadyMember && viewModel.candidates.first?.isInvited == false)
        #expect(harness.logs(.error).count == 1)
        #expect(harness.logs(.error).mentioning("u-2", "\(AppError.alreadyMember)").count == 1)
    }

    @Test func captionsNameWhatIsShared() {
        #expect(marta.caption == "In Kreuzberg Kickers")
        #expect(ayse.caption == "Played Sunset 5-a-side")
        #expect(marta.markingInvited().isInvited && marta.id == "u-2")
    }

    /// The same sheet over a tournament's invite repository: the routes are keyed by the tournament's id and the log
    /// lines name the tournament under the tournaments' category; a refusal of the tournament's own reaches the popup
    /// like any other.
    @Test func aTournamentTargetInvitesThroughTheTournamentsRepository() async {
        harness.invites.candidatesResult = .success([marta, ayse])
        let viewModel = harness.makeInvitePeopleViewModel(for: .tournament(id: "t1"))
        await viewModel.load()
        #expect(viewModel.target == .tournament(id: "t1") && harness.invites.candidateRequests == ["t1"])

        await viewModel.invite(marta)
        #expect(harness.invites.sentInvites == [FakeInviteRepository.SentInviteRequest(groupID: "t1", userID: "u-2")])
        #expect(viewModel.candidates[0].isInvited)
        #expect(harness.tournamentLogs(.info).mentioning("sent", "u-2", "tournament t1").count == 1)
        #expect(harness.logs().isEmpty, "tournament work is not logged under the groups")

        harness.invites.inviteResult = .failure(.inviteeAlreadyEntered)
        await viewModel.invite(ayse)
        #expect(harness.presentedError == .inviteeAlreadyEntered && !viewModel.candidates[1].isInvited)
        #expect(harness.tournamentLogs(.error).count == 1)
        #expect(harness.tournamentLogs(.error).mentioning("u-3", "\(AppError.inviteeAlreadyEntered)").count == 1)
    }
}
