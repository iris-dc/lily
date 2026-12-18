import SwiftUI
import Testing
@testable import lily

@MainActor
struct EventOpenerTests {
    private let events = FakeEventRepository()
    private let navigation = AppNavigation()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let opener: EventOpener

    init() {
        errorCenter = ErrorCenter(logger: logger)
        opener = EventOpener(events: events,
                             navigation: navigation,
                             places: ShellPlaceKeeper(over: navigation, logger: logger),
                             errorCenter: errorCenter,
                             logger: logger)
    }

    @Test func aKnownGameIsFetchedAndPushedOnTheChatsStack() async {
        events.result = .success([.fixture(id: "e1")])

        let opened = await opener.open(eventID: "e1", from: "a test")

        #expect(opened && events.fetchedEventIDs == ["e1"])
        #expect(navigation.selectedTab == .chat && navigation.chatPath.count == 1)
    }

    @Test func aGoneGameReachesThePopupWithOneWarning() async {
        events.result = .success([])

        let opened = await opener.open(eventID: "e1", from: "a notification")

        #expect(!opened && navigation.chatPath.isEmpty)
        #expect(errorCenter.current?.error == .eventNotFound)
        #expect(logger.count(in: .events, at: .warning) == 1)
        #expect(logger.hasLine(in: .events, at: .warning, mentioning: "e1", "a notification", "\(AppError.eventNotFound)"))
    }
}
