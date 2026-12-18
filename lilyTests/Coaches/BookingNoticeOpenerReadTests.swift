import Foundation
import SwiftUI
import Testing
@testable import lily

/// When the opener reads the caller's coach: before the landing for news, whose pane follows the answer, and
/// behind it for what is no news and stands on what the app already holds, so a sheet over the landing lowers
/// at the tap and never after a round trip. A landing that waited for the read is made only for the caller
/// who was told, in the session they were told in.
@MainActor
struct BookingNoticeOpenerReadTests {
    private let coach = SpyCoachProfileStore()
    private let changes = ChangeTracker()
    private let navigation = AppNavigation()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()

    private func makeOpener() -> BookingNoticeOpener {
        BookingNoticeOpener(coach: coach,
                            changes: changes,
                            places: ShellPlaceKeeper(over: navigation, identity: identity, logger: logger),
                            navigation: navigation,
                            logger: logger)
    }

    /// The Coaches stack with the session of `bookingID` alone over its root.
    private func path(_ bookingID: String, as role: BookingRole) -> NavigationPath {
        NavigationPath([SessionDestination(bookingID: bookingID, role: role)])
    }

    /// A row of Activity or a conversation's card was drawn from what the app holds: with a coach in the store
    /// the pane is known, so the session stands and the profile sheet is lowered before anything is read, and the
    /// coach is read behind the landing. News about a booking is still read first: the pane follows the answer.
    @Test func whatIsNoNewsLandsBeforeTheCoachIsReadAndNewsAfter() async {
        coach.coach = .fixture(id: TestFixtures.user.id)
        navigation.isProfilePresented = true
        var stoodAtTheRead: [NavigationPath] = []
        var sheetAtTheRead: [Bool] = []
        coach.onLoadIfStale = { [navigation] in
            stoodAtTheRead.append(navigation.coachesPath)
            sheetAtTheRead.append(navigation.isProfilePresented)
        }

        await makeOpener().open(for: .coach, bookingID: "b9", from: "Activity", tellingTheLists: false)

        #expect(stoodAtTheRead == [path("b9", as: .coach)] && sheetAtTheRead == [false], "landed, then read")
        #expect(navigation.coachesSegment == .coaching && coach.loadIfStaleCount == 1 && coach.reloadCount == 0)
        #expect(coach.quietLoadCount == 1, "quietly: the page that opened tells its own failure, and one popup is enough")
        #expect(changes.version == 0 && logger.count(in: .coaches, at: .info, mentioning: "Booking b9 opened from Activity") == 1)

        navigation.isProfilePresented = true
        await makeOpener().open(for: .coach, bookingID: "b10", from: "a notification")

        #expect(stoodAtTheRead.last == path("b9", as: .coach) && sheetAtTheRead.last == true, "read, then landed")
        #expect(navigation.coachesPath == path("b10", as: .coach) && !navigation.isProfilePresented && changes.version == 1)
        #expect(coach.quietLoadCount == 1, "news is read as before")
    }

    /// A row that drew its booking hands it on: the session's page is pushed with it, so it opens on what the
    /// row showed, on either side, and the row is no news.
    @Test func aRowsBookingTravelsWithTheSessionsPage() async {
        coach.coach = .fixture(id: TestFixtures.user.id)
        let (given, taken) = (Booking.fixture(id: "b12"), Booking.fixture(id: "b13"))

        await makeOpener().openRow(of: given, as: .coach, from: "Activity")
        #expect(navigation.coachesPath == NavigationPath([SessionDestination(booking: given, role: .coach)]))
        #expect(navigation.coachesPath != path("b12", as: .coach), "the id alone would open an empty page")
        #expect(navigation.coachesSegment == .coaching && coach.quietLoadCount == 1)

        await makeOpener().openRow(of: taken, as: .booker, from: "Activity")
        #expect(navigation.coachesPath == NavigationPath([SessionDestination(booking: taken, role: .booker)]))
        #expect(navigation.coachesSegment == .mySessions && changes.version == 0 && coach.loadIfStaleCount == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking b13 opened from Activity") == 1)
    }

    /// What is no news still asks when the store knows of no coach: the pane cannot be told without the answer.
    @Test func aRowOfSomeoneTheStoreKnowsNoCoachOfIsAskedAboutFirst() async {
        coach.hasLoaded = true
        coach.reloaded = .fixture(id: TestFixtures.user.id)

        await makeOpener().open(for: .coach, bookingID: "b11", from: "Activity", tellingTheLists: false)

        #expect(coach.reloadCount == 1 && coach.loadIfStaleCount == 0 && navigation.coachesSegment == .coaching)
        #expect(navigation.coachesPath == path("b11", as: .coach) && changes.version == 0)
    }

    /// The caller signs out while a notice's landing waits for the coach's read: the landing is not made over
    /// the sign-out's reset, where it would leave Coaches selected and the session's page on its stack for
    /// whoever comes next.
    @Test func aLandingThatWaitedThroughASignOutIsNotMade() async {
        coach.coach = .fixture(id: TestFixtures.user.id)
        navigation.selectedTab = .home
        coach.onLoadIfStale = { [navigation, identity] in
            identity.currentUserID = nil
            navigation.sessionDidEnd()
        }

        await makeOpener().open(for: .coach, bookingID: "b20", from: "a notification")

        #expect(navigation.selectedTab == .explore && navigation.coachesSegment == .find, "as the sign-out left them")
        #expect(navigation.coachesPath.isEmpty && navigation.coachesLanding == 0)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "Booking b20", "previous caller dropped") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "opened from") == 0)
    }

    /// The same person signed out and in again while the read was out: the shell they were told in is gone,
    /// and so is the landing. A pack's notice waits the same way and is dropped the same way.
    @Test func aLandingThatWaitedThroughASignOutAndTheSamePersonsSignInIsNotMade() async {
        coach.coach = .fixture(id: TestFixtures.user.id)
        coach.onLoadIfStale = { [navigation] in navigation.sessionDidEnd() }

        await makeOpener().open(for: .coach, bookingID: "b21", from: "a notification")
        await makeOpener().open(for: .coach, packID: "p1", from: "a notification", tellingTheLists: true)

        #expect(navigation.selectedTab == .explore && navigation.coachesSegment == .find)
        #expect(navigation.coachesPath.isEmpty && navigation.coachesLanding == 0)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "session that ended dropped") == 2)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "opened from") == 0)

        coach.onLoadIfStale = nil
        await makeOpener().open(for: .coach, bookingID: "b21", from: "a notification")
        #expect(navigation.coachesPath == path("b21", as: .coach), "a notice tapped in the new session lands")
    }
}
