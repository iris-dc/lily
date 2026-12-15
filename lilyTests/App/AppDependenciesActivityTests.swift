import Foundation
import SwiftUI
import Testing
@testable import lily

/// Activity's coach sessions as the composition root wires them, over the mock world: the caller's finished
/// sessions with Marta, the mock coach's finished lessons with Piotr beside them, none in a build without
/// coaches, and a row's way to the session's page on the Coaches tab.
@MainActor
struct AppDependenciesActivityTests {
    /// Piotr's lesson of four weeks ago, the one before `MockCoachFixtures.piotrFinishedSessionID`.
    private static let piotrEarlierSessionID = "b00c1e00-0000-4000-8000-000000000025"

    @Test func theMockCallersFinishedSessionsStandInActivityLatestFirst() async {
        let dependencies = await makeSignedInMockDependencies()
        let viewModel = dependencies.makeActivityViewModel()

        await viewModel.load()

        let (ids, roles) = (viewModel.sessions.map(\.id), viewModel.sessions.map(\.role))
        #expect(ids == [MockCoachFixtures.callerFinishedBookingID, MockCoachFixtures.callerNotedBookingID])
        #expect(roles == [.booker, .booker], "someone who is no coach took them all")
        #expect(viewModel.phase == .arrived && dependencies.errorCenter.current == nil)
        #expect(dependencies.myBookings.hasLoaded, "read through the caller's bookings store")
    }

    @Test func theMockCoachAlsoSeesTheLessonsTheyGave() async {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let viewModel = dependencies.makeActivityViewModel()

        await viewModel.load()

        let (ids, roles) = (viewModel.sessions.map(\.id), viewModel.sessions.map(\.role))
        #expect(ids == [MockCoachFixtures.callerFinishedBookingID, MockCoachFixtures.callerNotedBookingID,
                        MockCoachFixtures.piotrFinishedSessionID, Self.piotrEarlierSessionID])
        #expect(roles == [.booker, .booker, .coach, .coach] && dependencies.errorCenter.current == nil)
    }

    /// The caller's bookings are loaded and hold finished sessions; a build without the feature still lists none.
    @Test func aBuildWithoutCoachesShowsNoSessions() async {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let viewModel = dependencies.makeActivityViewModel(coaches: false)

        await viewModel.load()

        #expect(viewModel.phase == .arrived && viewModel.sessions.isEmpty)
        #expect(!dependencies.myCoach.hasLoaded, "and nothing of coaches is asked for it")
    }

    /// The session's page is not built a second time on the profile sheet: the row lowers the sheet and lands on
    /// the Coaches tab, the session the one page over My sessions.
    @Test func aTakenSessionsRowShowsItsPageOverMySessionsAndLowersTheProfileSheet() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let viewModel = dependencies.makeActivityViewModel()
        await viewModel.load()
        let session = try #require(viewModel.sessions.first)
        let navigation = dependencies.navigation
        navigation.isProfilePresented = true

        await viewModel.open(session)

        let page = SessionDestination(booking: session.booking, role: .booker)
        #expect(session.id == MockCoachFixtures.callerFinishedBookingID)
        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .mySessions)
        #expect(navigation.coachesPath == NavigationPath([page]) && !navigation.isProfilePresented)
    }

    /// The caller's bookings hold only what they booked, so the row's own booking is all the page of a session
    /// they gave can open on: it travels with the destination, and the page starts whole.
    @Test func aGivenSessionsRowShowsItsPageOverCoachingWithTheRowsBooking() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let viewModel = dependencies.makeActivityViewModel()
        await viewModel.load()
        let given = viewModel.sessions.first { $0.role == .coach }
        let session = try #require(given)
        let navigation = dependencies.navigation

        await viewModel.open(session)

        let page = SessionDestination(booking: session.booking, role: .coach)
        #expect(session.id == MockCoachFixtures.piotrFinishedSessionID)
        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .coaching)
        #expect(navigation.coachesPath == NavigationPath([page]))
        #expect(dependencies.myBookings.booking(id: session.id) == nil, "no store holds a session the caller gave")
        #expect(dependencies.makeSessionPageViewModel(for: page).booking == session.booking, "so the page opens on the row's")
    }
}
