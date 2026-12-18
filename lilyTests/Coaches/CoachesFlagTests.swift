import Foundation
import Testing
@testable import lily

/// A build without the coaches feature behaves as one that never heard of it: nothing lands on the tab that is
/// not there, a notice opens nothing, and the inbox, a tapped notification and a conversation offer no way to one.
@MainActor
struct CoachesFlagTests {
    private let logger = SpyLogger()
    private let withoutCoaches = AppNavigation(tabs: AppTab.shown(coaches: false, chat: true))

    private static let notices = [ContractSamples.inboxBookingRequested, ContractSamples.inboxBookingApproved,
                                  ContractSamples.inboxBookingDeclined, ContractSamples.inboxBookingCancelled,
                                  ContractSamples.inboxBookingReminder]

    @Test func aLandingOnATabThatIsNotThereMovesNothing() {
        withoutCoaches.selectedTab = .home
        withoutCoaches.isProfilePresented = true

        withoutCoaches.showCoaches(.coaching)

        #expect(!withoutCoaches.shows(.coaches) && withoutCoaches.selectedTab == .home)
        #expect(withoutCoaches.coachesSegment == .find && withoutCoaches.coachesLanding == 0)
        #expect(withoutCoaches.isProfilePresented && !withoutCoaches.keepsTabBarWhole)
        #expect(AppNavigation().shows(.coaches), "the feature ships switched on")
    }

    @Test func aNoticeOpensNothingAndAsksNothing() async {
        let (coach, changes) = (SpyCoachProfileStore(), ChangeTracker())
        coach.coach = .fixture(id: TestFixtures.user.id)
        let opener = BookingNoticeOpener(coach: coach,
                                         changes: changes,
                                         places: ShellPlaceKeeper(over: withoutCoaches, logger: logger),
                                         navigation: withoutCoaches,
                                         logger: logger)

        await opener.open(for: .coach, bookingID: "b1", from: "notice i1")

        #expect(withoutCoaches.selectedTab == .explore && changes.version == 0 && coach.loadIfStaleCount == 0)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Booking b1 not opened", "switched off") == 1)
    }

    /// Hidden, so neither drawn nor captioned on the Chats row nor counted by the badge, which all ask `isVisible`.
    @Test func theInboxHidesEveryBookingNotice() throws {
        for json in Self.notices {
            let item = try ContractSamples.decode(InboxItem.self, from: json)
            #expect(item.isVisible(coaches: true) && !item.isVisible(coaches: false), "\(item.kind.wireName)")
        }
        let timeline = InboxTimeline.rows(try Self.notices.map { try ContractSamples.decode(InboxItem.self, from: $0) })
        #expect(!timeline.isEmpty, "with the feature on they are the inbox's rows")
    }

    @Test func aBookingNotificationAsksForNothing() throws {
        let keys = AppConfig.Push.Payload.self
        for kind in [keys.bookingUpdate, keys.bookingReminder] {
            let userInfo: [AnyHashable: Any] = [keys.kind: kind, keys.bookingID: "b1", keys.recipientRole: "coach"]
            #expect(PushPayload.tap(from: userInfo, coaches: true) == .booking(id: "b1", role: .coach))
            #expect(PushPayload.tap(from: userInfo, coaches: false) == nil)
        }
        let game: [AnyHashable: Any] = [keys.kind: keys.eventReminder, keys.eventID: "e1"]
        #expect(PushPayload.tap(from: game, coaches: false) == .event(id: "e1"), "the other kinds are untouched")
    }

    @Test func aConversationShowsNoRequestCard() throws {
        let request = try ContractSamples.decode(ChatMessage.self, from: ContractSamples.bookingRequestedRow)
        let line = ChatMessage.fixture(id: "01ARYZ6S41TSV4RRFFQ69G5FAW", senderUserID: "sub-2", sentAt: request.sentAt + 60)

        let rows = ChatTimeline.rows(ChatTimeline.Input(messages: [request, line], currentUserID: "sub-9", showsBookings: false))

        #expect(rows.count == 2 && !rows.contains(.system(request)), "the day and the message; the card is gone")
        #expect(ChatTimeline.rows(ChatTimeline.Input(messages: [request, line], showsBookings: true)).contains(.system(request)))
    }
}
