import Foundation
import Testing
@testable import lily

/// The edit form when the backend will not move the event's start again today: the start goes back to the stored
/// one, the rest of what was typed stays to be saved, the popup names the start, and nothing is sent a second time.
@MainActor
struct EditEventStartMovesTests {
    nonisolated private static let now = Date(timeIntervalSince1970: 1_800_000_000)

    private let repository = FakeEventRepository()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let event = SportEvent.fixture(id: "e",
                                           title: "Old title",
                                           startsAt: EditEventStartMovesTests.now.addingTimeInterval(.day),
                                           hostUserId: "host",
                                           isJoined: true)
    private let viewModel: EditEventViewModel

    init() {
        errorCenter = ErrorCenter(logger: logger)
        repository.result = .success([event])
        viewModel = EditEventViewModel(event: event,
                                       repository: repository,
                                       geocoder: MockGeocodingService(),
                                       errorCenter: errorCenter,
                                       logger: logger,
                                       tryAgainDelay: .zero,
                                       now: { Self.now },
                                       currencyCode: EventDraft.testCurrencyCode,
                                       onChange: { _ in })
    }

    @Test func aRefusedMovePutsTheStartBackAndKeepsTheRest() async {
        viewModel.draft.title = "New title"
        viewModel.draft.startsAt = event.startsAt.addingTimeInterval(.hour)
        repository.nextUpdateError = AppError.startMovesSpent(retryAfter: 5 * .hour)

        await viewModel.submit()

        #expect(repository.updatedDrafts.count == 1, "an allowance used up is never asked for again by itself")
        #expect(errorCenter.current?.error == .startMovesSpent(retryAfter: 5 * .hour))
        #expect(viewModel.draft.startsAt == event.startsAt && viewModel.draft.title == "New title")
        #expect(!viewModel.isDone && viewModel.canSubmit, "the rest of the form is still to be saved")
        #expect(logger.count(in: .events, at: .warning, mentioning: "Update of event e failed") == 1)
        #expect(logger.messages(in: .events, at: .error).isEmpty)
    }

    /// The second Save carries the stored start, which the backend always takes.
    @Test func savingAgainSendsTheStoredStart() async {
        viewModel.draft.title = "New title"
        viewModel.draft.startsAt = event.startsAt.addingTimeInterval(.hour)
        repository.nextUpdateError = AppError.startMovesSpent(retryAfter: 5 * .hour)
        await viewModel.submit()

        await viewModel.submit()

        #expect(viewModel.isDone)
        #expect(repository.updatedDrafts.last?.draft.startsAt == event.startsAt)
        #expect(repository.updatedDrafts.last?.draft.title == "New title")
    }

    /// With nothing but the start changed there is nothing left to save once it is back.
    @Test func aMoveAloneLeavesNothingToSave() async {
        viewModel.draft.startsAt = event.startsAt.addingTimeInterval(.hour)
        repository.nextUpdateError = AppError.startMovesSpent(retryAfter: .hour)

        await viewModel.submit()

        #expect(!viewModel.hasChanges && !viewModel.canSubmit)
    }

    /// The popup names what is held, for how long, and what still saves.
    @Test func thePopupNamesTheStartTheWaitAndTheRest() {
        let message = ErrorMessageMapper.message(for: .startMovesSpent(retryAfter: 5 * .hour))

        #expect(message.title == localized("The start can't move again yet"))
        #expect(message.body.contains(AppBranding.Waits.tryAgain(after: 5 * .hour)))
        #expect(message.body.contains(localized("Your other changes can still be saved with the start as it was.")))
    }
}
