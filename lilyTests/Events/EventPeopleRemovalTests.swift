import Foundation
import Testing
@testable import lily

/// The host's one action on "Who's in": taking somebody out of their own game. Who is offered it, what a landed
/// removal does, and what the backend's refusals and a lost answer leave on screen.
@MainActor
struct EventPeopleRemovalTests {
    private let me = TestFixtures.user.id
    private let logger = SpyLogger()
    private let repository = FakeEventRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let changes = ChangeTracker()
    private let errorCenter: ErrorCenter
    private var host: EventParticipant { .fixture(userId: me, displayName: "Test Person", isHost: true) }
    private let marta = EventParticipant.fixture(userId: "u-marta", displayName: "Marta")
    private let jonas = EventParticipant.fixture(userId: "u-jonas", displayName: "Jonas")

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    /// The caller's own game with Marta and Jonas in it, the list loaded. The game starts an hour after the
    /// clock's first reading.
    private func makeLoaded(hostUserId: String? = nil, clock: DateClock? = nil) async -> EventPeopleViewModel {
        let clock = clock ?? DateClock()
        let event = SportEvent.fixture(capacity: 4,
                                       participants: 3,
                                       startsAt: clock.now.addingTimeInterval(.hour),
                                       hostUserId: hostUserId ?? me,
                                       isJoined: true)
        repository.result = .success([event])
        repository.participantsResult = .success([host, marta, jonas])
        let viewModel = EventPeopleViewModel(event: event,
                                             repository: repository,
                                             identity: identity,
                                             changes: changes,
                                             errorCenter: errorCenter,
                                             logger: logger,
                                             tryAgainDelay: .zero,
                                             now: { clock.now })
        await viewModel.load()
        return viewModel
    }

    @Test func onlyTheHostIsOfferedRemoveAndNeverOnTheirOwnRow() async {
        let hosting = await makeLoaded()
        #expect(hosting.canRemove(marta) && hosting.canRemove(jonas) && !hosting.canRemove(host))

        let playing = await makeLoaded(hostUserId: "u-marta")
        #expect(!playing.canRemove(jonas) && !playing.canRemove(marta) && !playing.canRemove(host))

        identity.currentUserID = nil
        #expect(!hosting.canRemove(marta), "a guest hosts nothing")
    }

    /// The backend takes nobody out of a game that has begun, so the host is offered no removal from its start on.
    @Test func noRemovalIsOfferedOnceTheGameBegan() async {
        let clock = DateClock()
        let viewModel = await makeLoaded(clock: clock)
        #expect(viewModel.canRemove(marta))

        clock.advance(by: .hour)

        #expect(!viewModel.canRemove(marta) && !viewModel.canRemove(jonas), "at its start the game has begun")
    }

    /// A row drawn before the start still sends: the refusal is said in the removal's own words, the list is read
    /// again, and nothing was removed.
    @Test func aRemovalRefusedBecauseTheGameBeganSaysSo() async {
        let viewModel = await makeLoaded()
        repository.removalError = AppError.eventRemoval(.gameBegan)

        await viewModel.remove(marta)

        #expect(errorCenter.current?.error == .eventRemoval(.gameBegan))
        #expect(viewModel.going == [marta, jonas] && repository.participantsRequests.count == 2 && changes.version == 0)
        #expect(logger.count(in: .events, at: .warning, mentioning: "Removing u-marta", "failed") == 1)
        #expect(logger.messages(in: .events, at: .error).isEmpty, "a refusal the screen expects is no fault")
        let message = ErrorMessageMapper.message(for: .eventRemoval(.gameBegan))
        #expect(message.title == "This event has already started")
        #expect(message.body == "Nobody can be removed from it any more.")
    }

    /// The row goes, the game is the host's fresh copy, and the detail and the lists are told once.
    @Test func aLandedRemovalDropsTheRowAndTellsTheLists() async {
        let viewModel = await makeLoaded()

        await viewModel.remove(marta)

        #expect(repository.removals.map(\.userID) == ["u-marta"] && repository.removals.first?.eventID == "e")
        #expect(viewModel.going == [jonas] && viewModel.event.participantCount == 2 && !viewModel.isBusy)
        #expect(changes.version == 1 && errorCenter.current == nil)
        #expect(logger.count(in: .events, at: .info, mentioning: "Removing u-marta", "succeeded") == 1)
    }

    /// Nobody but the host asks, and never for the host: nothing is sent.
    @Test func aRemovalNobodyMayAskForSendsNothing() async {
        let viewModel = await makeLoaded(hostUserId: "u-marta")
        await viewModel.remove(jonas)
        let own = await makeLoaded()
        await own.remove(host)

        #expect(repository.removals.isEmpty && changes.version == 0)
    }

    /// The person had left already: the popup says so, and the list was read again first, so the row is gone too.
    @Test func aPersonAlreadyOutIsSaidAndTheListIsReadAgain() async {
        let viewModel = await makeLoaded()
        repository.removalError = AppError.eventRemoval(.alreadyOut)
        repository.participantsResult = .success([host, jonas])

        await viewModel.remove(marta)

        #expect(errorCenter.current?.error == .eventRemoval(.alreadyOut))
        #expect(viewModel.going == [jonas] && repository.participantsRequests.count == 2)
        #expect(changes.version == 0, "nothing was removed by this tap")
        #expect(logger.count(in: .events, at: .warning, mentioning: "Removing u-marta", "failed") == 1)
        #expect(logger.messages(in: .events, at: .error).isEmpty, "a refusal the screen expects is no fault")
    }

    /// The backend commits before it answers: a lost answer is read back, and a list without the person means the
    /// removal landed, with no popup.
    @Test(arguments: [AppError.network, .participationFailed])
    func aLostAnswerIsReadBackBeforeAnyPopup(lost: AppError) async {
        let viewModel = await makeLoaded()
        repository.removalError = lost
        repository.participantsResult = .success([host, jonas])

        await viewModel.remove(marta)

        #expect(errorCenter.current == nil && viewModel.going == [jonas])
        #expect(changes.version == 1, "the detail and the lists read the game again")
    }

    /// The same failure with the person still listed is a failure: said, and nothing changes.
    @Test func aLostAnswerThatDidNotLandIsSaid() async {
        let viewModel = await makeLoaded()
        repository.removalError = AppError.network

        await viewModel.remove(marta)

        #expect(errorCenter.current?.error == .network && viewModel.going == [marta, jonas] && changes.version == 0)
    }

    /// A game that is not there any more (cancelled, or a private group's after the caller left the group) closes
    /// the page, from the list's own load and from a removal alike; the tracker tells the detail under it.
    @Test func aGameThatIsGoneClosesThePage() async {
        let viewModel = await makeLoaded()
        repository.removalError = AppError.eventNotFound

        await viewModel.remove(marta)

        #expect(viewModel.isGone && errorCenter.current?.error == .eventNotFound && changes.version == 1)
        #expect(repository.participantsRequests.count == 1, "nothing is read back of a game that is gone")
        #expect(logger.messages(in: .events, at: .error).isEmpty, "a game that is gone is a state, not a fault")

        let other = await makeLoaded()
        repository.participantsResult = .failure(.eventNotFound)
        await other.load()
        #expect(other.isGone && changes.version == 2)
        #expect(logger.count(in: .events, at: .info, mentioning: "no longer there", "list of people") == 2)
    }

    /// A refusal that says nothing about the game leaves the page open.
    @Test func anotherRefusalKeepsThePage() async {
        let viewModel = await makeLoaded()
        repository.removalError = AppError.notHost

        await viewModel.remove(marta)

        #expect(!viewModel.isGone && errorCenter.current?.error == .notHost && changes.version == 0)
    }
}
