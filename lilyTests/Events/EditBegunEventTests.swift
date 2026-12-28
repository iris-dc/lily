import Foundation
import Testing
@testable import lily

/// The host's edit around the start. The backend takes a start sent back as stored whatever the hour, and moves no
/// start of a game that began: the form holds only a start that moved to the margin, and once the game began it
/// shows the start and saves the stored one. Its finish is the stored one or one inside the backend's window.
@MainActor
struct EditBegunEventTests {
    nonisolated private static let now = Date(timeIntervalSince1970: 1_800_000_000)

    private let repository = FakeEventRepository()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let changed = Recorded<SportEvent>()
    private let clock = DateClock(now)

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    private func game(startingIn lead: TimeInterval) -> SportEvent {
        .fixture(id: "e",
                 title: "Old title",
                 capacity: 4,
                 participants: 3,
                 startsAt: Self.now.addingTimeInterval(lead),
                 hostUserId: "host",
                 isJoined: true)
    }

    /// The same game stored with a finish `length` after its start.
    private func game(startingIn lead: TimeInterval, lasting length: TimeInterval) -> SportEvent {
        let event = game(startingIn: lead)
        var draft = EventDraft(editing: event)
        draft.endsAt = event.startsAt.addingTimeInterval(length)
        return event.updating(with: draft)
    }

    private func makeViewModel(for event: SportEvent) -> EditEventViewModel {
        let clock = clock
        repository.result = .success([event])
        return EditEventViewModel(event: event,
                                  repository: repository,
                                  geocoder: MockGeocodingService(),
                                  errorCenter: errorCenter,
                                  logger: logger,
                                  tryAgainDelay: .zero,
                                  now: { clock.now },
                                  currencyCode: EventDraft.testCurrencyCode,
                                  onChange: changed.record)
    }

    /// A game that starts in a few seconds takes a new title: its start is not a new one.
    @Test func aStartLeftWhereItIsStandsInsideTheMargin() async {
        let soon = game(startingIn: AppConfig.Events.Editing.startMargin - 1)
        let viewModel = makeViewModel(for: soon)
        #expect(viewModel.fixedStart == nil && viewModel.issues.isEmpty)

        viewModel.draft.title = "New title"
        #expect(viewModel.canSubmit)
        await viewModel.submit()

        #expect(viewModel.isDone && repository.updatedDrafts.last?.draft.startsAt == soon.startsAt)
    }

    /// Moving that start by a second makes it a new one, which the margin holds.
    @Test func aStartThatMovedIsStillHeldToTheMargin() {
        let viewModel = makeViewModel(for: game(startingIn: AppConfig.Events.Editing.startMargin - 1))

        viewModel.draft.startsAt = viewModel.draft.startsAt.addingTimeInterval(-1)

        #expect(viewModel.issues == [.startsAtTooSoon] && !viewModel.canSubmit)
    }

    /// A game that began an hour ago: the form shows its start, nothing is wrong with the draft, and the title,
    /// the place and the spots are saved with the start as stored.
    @Test func aGameThatBeganKeepsItsStartAndTakesTheRest() async {
        let begun = game(startingIn: -.hour)
        let viewModel = makeViewModel(for: begun)
        #expect(viewModel.fixedStart == begun.startsAt)
        #expect(viewModel.issues.isEmpty && !viewModel.hasChanges && !viewModel.canSubmit)

        viewModel.draft.title = "New title"
        viewModel.draft.capacity = 6
        #expect(viewModel.canSubmit)
        await viewModel.submit()

        #expect(viewModel.updatedEvent?.title == "New title" && viewModel.updatedEvent?.startsAt == begun.startsAt)
        #expect(repository.updatedDrafts.map(\.draft.startsAt) == [begun.startsAt])
        #expect(changed.values.map(\.title) == ["New title"] && errorCenter.current == nil)
    }

    /// The sheet was open with another start in its picker when the game began: the start on show is the stored
    /// one again, a moved start alone is nothing to save, and what is saved carries the stored start.
    @Test func aStartMovedBeforeTheGameBeganIsNotSavedAfter() async {
        let about = game(startingIn: .minute)
        let viewModel = makeViewModel(for: about)
        viewModel.draft.startsAt = about.startsAt.addingTimeInterval(.day)
        #expect(viewModel.fixedStart == nil && viewModel.canSubmit)

        clock.advance(by: 2 * .minute)
        #expect(viewModel.fixedStart == about.startsAt)
        #expect(!viewModel.hasChanges && !viewModel.canSubmit && viewModel.issues.isEmpty)

        viewModel.draft.title = "New title"
        await viewModel.submit()
        #expect(repository.updatedDrafts.map(\.draft.startsAt) == [about.startsAt])
        #expect(viewModel.draft.startsAt == about.startsAt, "the draft on screen is what was saved")
    }

    /// A game that began thirty hours ago: the usual length after its start lies further back than the backend
    /// takes a new instant, so "Add end time" lands on the first finish its picker offers, and Save sends it.
    @Test func aFinishAddedToAGameLongBegunIsOneTheBackendTakes() async {
        let viewModel = makeViewModel(for: game(startingIn: -30 * .hour))
        let offered = viewModel.draft.finishRange(from: viewModel.earliestFinish, upTo: viewModel.latestTime)
        #expect(offered.lowerBound == InstantWindow.forms.pickerEarliest(now: Self.now))

        let added = viewModel.draft.proposedFinish(from: viewModel.earliestFinish, upTo: viewModel.latestTime)
        viewModel.draft.endsAt = added

        #expect(added == offered.lowerBound && InstantWindow.backend.admits(added, now: Self.now))
        #expect(viewModel.issues.isEmpty && viewModel.canSubmit)
        await viewModel.submit()
        #expect(viewModel.isDone && repository.updatedDrafts.last?.draft.endsAt == added)
    }

    /// A game that began half an hour ago is given the usual length, as one that has not begun is.
    @Test func aFinishAddedToAGameJustBegunIsTheUsualLength() {
        let viewModel = makeViewModel(for: game(startingIn: -30 * .minute))

        let added = viewModel.draft.proposedFinish(from: viewModel.earliestFinish, upTo: viewModel.latestTime)

        #expect(added == viewModel.draft.startsAt.addingTimeInterval(AppConfig.Events.Creation.proposedDuration))
    }

    /// The stored finish of a game long begun is sent back as it is; another one further back than the window
    /// is the backend's bare 400, so the form holds Save and says why.
    @Test func aNewFinishFurtherBackThanTheWindowHoldsSaveAndTheStoredOneDoesNot() {
        let begun = game(startingIn: -30 * .hour, lasting: 2 * .hour)
        let viewModel = makeViewModel(for: begun)
        viewModel.draft.title = "New title"
        #expect(viewModel.issues.isEmpty && viewModel.canSubmit, "the stored finish is no new instant")

        viewModel.draft.endsAt = begun.startsAt.addingTimeInterval(3 * .hour)
        #expect(viewModel.issues == [.endsTooFarBack] && !viewModel.canSubmit)
        #expect(AppBranding.Events.Create.message(for: .endsTooFarBack) == "Pick a time no more than 23 hours back")

        viewModel.draft.endsAt = InstantWindow.forms.earliest(now: Self.now)
        #expect(viewModel.issues.isEmpty && viewModel.canSubmit, "the window's first instant is taken")
    }

    /// The backend's refusal of a moved start (the game began between the read and the write) is a state the
    /// screen shows: the popup, a warning, the sheet open with the draft.
    @Test func theBackendsRefusalOfAMovedStartIsAWarningAndKeepsTheSheet() async {
        let viewModel = makeViewModel(for: game(startingIn: .hour))
        viewModel.draft.startsAt = viewModel.draft.startsAt.addingTimeInterval(.day)
        repository.updateError = AppError.overtaken(.eventBegan)

        await viewModel.submit()

        #expect(errorCenter.current?.error == .overtaken(.eventBegan) && !viewModel.isDone && changed.values.isEmpty)
        #expect(logger.count(in: .events, at: .warning, mentioning: "Update of event e failed") == 1)
        #expect(logger.messages(in: .events, at: .error).isEmpty)
    }

    /// `EVENT_STARTED` closes the invites where an invite earns it; on an edit it is about the start.
    @Test func theRemoteRepositoryRestatesEventStartedOnAnEdit() async {
        let client = FakeAPIClient()
        let remote = RemoteEventRepository(client: client)
        let begun = game(startingIn: -.hour)
        client.error = APIError.http(status: 409, body: APIErrorBody(code: "EVENT_STARTED", message: "m"))

        await #expect(throws: AppError.overtaken(.eventBegan)) {
            try await remote.update(id: begun.id, EventDraft(editing: begun))
        }
        let message = ErrorMessageMapper.message(for: .overtaken(.eventBegan))
        #expect(message.title == "This event has already started" && message.body == "Its start can't change any more.")
    }

    /// The payload of a begun game's edit carries its own start, unchanged.
    @Test func theEditOfABegunGameSendsItsOwnStartBack() throws {
        let begun = game(startingIn: -.hour)
        let payload = try #require(UpdateEventPayload(draft: EventDraft(editing: begun)))

        #expect(payload.startsAt == begun.startsAt)
    }
}
