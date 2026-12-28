import Foundation
import Observation
import Testing
@testable import lily

/// A draft whose start passed its margin while the form stood open. The clock is not an observed value, so the
/// button stays drawn enabled; the tap then publishes the issues again, sends nothing and says so in the log.
@MainActor
struct EventDraftAgedStartTests {
    private let clock = DateClock()
    private let repository = FakeEventRepository()
    private let groupRepository = FakeGroupRepository()
    private let identity = FakeIdentityProvider()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter

    init() {
        errorCenter = ErrorCenter(logger: logger)
        identity.currentUserID = repository.hostUserID
    }

    private func makeCreateViewModel() -> CreateEventViewModel {
        let clock = clock
        let groups = MyGroupsStore(repository: groupRepository,
                                   identity: identity,
                                   changes: ChangeTracker(),
                                   errorCenter: errorCenter,
                                   logger: logger)
        return CreateEventViewModel(repository: repository,
                                    identity: identity,
                                    locationService: MockLocationService(),
                                    geocoder: MockGeocodingService(),
                                    groups: groups,
                                    errorCenter: errorCenter,
                                    logger: logger,
                                    now: { clock.now },
                                    currencyCode: EventDraft.testCurrencyCode,
                                    tryAgainDelay: .zero,
                                    onCreated: { _ in })
    }

    private func makeEditViewModel(for event: SportEvent) -> EditEventViewModel {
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
                                  onChange: { _ in })
    }

    @Test func aCreateWhoseStartAgedPastTheMarginIsHeldVisibly() async {
        let viewModel = makeCreateViewModel()
        viewModel.draft.fillRequired()
        viewModel.draft.startsAt = clock.now.addingTimeInterval(AppConfig.Events.Creation.minimumLeadTime + .minute)
        #expect(viewModel.canSubmit)
        clock.advance(by: 2 * .minute)

        await confirmation("the views are told to read the issues again") { republished in
            withObservationTracking {
                _ = viewModel.canSubmit
            } onChange: {
                republished()
            }
            await viewModel.submit()
        }

        #expect(viewModel.issues == [.startsAtTooSoon] && !viewModel.canSubmit)
        #expect(repository.createdDrafts.isEmpty && errorCenter.current == nil)
        #expect(logger.count(in: .events, at: .debug, mentioning: "Create held") == 1)
    }

    @Test func anEditWhoseMovedStartAgedPastTheMarginIsHeldVisibly() async {
        let event = SportEvent.fixture(id: "e", startsAt: clock.now.addingTimeInterval(.day), hostUserId: "host")
        let viewModel = makeEditViewModel(for: event)
        viewModel.draft.startsAt = clock.now.addingTimeInterval(AppConfig.Events.Editing.startMargin + .minute)
        #expect(viewModel.canSubmit)
        clock.advance(by: 2 * .minute)

        await confirmation("the views are told to read the issues again") { republished in
            withObservationTracking {
                _ = viewModel.canSubmit
            } onChange: {
                republished()
            }
            await viewModel.submit()
        }

        #expect(viewModel.issues == [.startsAtTooSoon] && !viewModel.canSubmit)
        #expect(repository.updatedDrafts.isEmpty && errorCenter.current == nil)
        #expect(logger.count(in: .events, at: .debug, mentioning: "Update of event e held") == 1)
    }

    /// A second tap while the first is out, or a Save with nothing changed, is no news: nothing is published.
    @Test func aTapThatHasNothingToSayPublishesNothing() async {
        let event = SportEvent.fixture(id: "e", startsAt: clock.now.addingTimeInterval(.day), hostUserId: "host")
        let viewModel = makeEditViewModel(for: event)

        await viewModel.submit()

        #expect(logger.messages(in: .events, at: .debug).isEmpty && repository.updatedDrafts.isEmpty)
    }
}
