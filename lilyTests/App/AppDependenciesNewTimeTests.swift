import Foundation
import SwiftUI
import Testing
@testable import lily

/// A session's new time through the composition root, on the mock world: the page of free starts stands on the
/// Coaches path over the session's page and is popped when its proposal landed; the session's page shows the
/// proposal at once, from the booking handed back to it, and the other side's answer moves the session or leaves
/// it where it was. Which starts the page offers, and what a refusal does, is in `AppDependenciesNewTimeMoveTests`.
@MainActor
struct AppDependenciesNewTimeTests {
    private typealias Copy = AppBranding.Coaches.NewTime

    /// The caller asks for another time for their confirmed session: the page of starts is pushed over the
    /// session's, the proposal pops it, and the session's page reads "Waiting for Aylin" before it has read
    /// anything, with the way to withdraw, which asks first and leaves the session where it was.
    @Test func aNewTimeIsPickedOverTheSessionsPageAndTheProposalLeadsBackToIt() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let id = MockCoachFixtures.callerUpcomingBookingID
        let session = SessionDestination(bookingID: id, role: .booker)
        dependencies.navigation.pushOnCoaches(session)
        let page = dependencies.makeSessionPageViewModel(for: session)
        await page.loadIfStale()
        let booking = try #require(page.booking)

        let destination = try #require(page.newTimeDestination)
        page.pickNewTime()
        var over = NavigationPath([session])
        over.append(NewTimeDestination(booking: booking, role: .booker))
        #expect(dependencies.navigation.coachesPath == over, "the page of starts stands on the tab's path")

        let picker = dependencies.makeNewTimeViewModel(for: destination)
        let start = try #require(await picker.firstFreeStart())
        picker.select(.free(startsAt: start))
        let landed = await picker.propose()

        #expect(landed && dependencies.errorCenter.current == nil)
        #expect(dependencies.navigation.coachesPath == NavigationPath([session]), "the session's page shows again")
        let card = try #require(page.proposedTime, "the card stands before the page's own read")
        #expect(card.part == .waits && card.proposal.startsAt == start && card.currentStart == booking.startsAt)
        #expect(card.waitingLine == Copy.waiting(for: "Aylin") && !page.actions.contains(.newTime))
        #expect(dependencies.myBookings.booking(id: id)?.proposal?.startsAt == start, "My sessions follows")
        await page.loadIfStale()
        #expect(page.proposedTime == card && dependencies.errorCenter.current == nil, "which confirms it")

        page.askToWithdrawProposal()
        #expect(page.confirmation == .withdrawProposal && page.proposedTime != nil)
        await page.confirm(.withdrawProposal)
        #expect(page.proposedTime == nil && page.booking?.startsAt == booking.startsAt)
        #expect(page.actions.contains(.newTime) && dependencies.errorCenter.current == nil)
    }

    /// The caller went back before the proposal landed: nothing more is popped, and the session's page, which
    /// shows by then, takes the booking all the same.
    @Test func aProposalThatLandsAfterItsPageWasLeftPopsNothing() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let id = MockCoachFixtures.callerUpcomingBookingID
        let session = SessionDestination(bookingID: id, role: .booker)
        dependencies.navigation.pushOnCoaches(session)
        let page = dependencies.makeSessionPageViewModel(for: session)
        let destination = try #require(page.newTimeDestination)
        dependencies.navigation.pushOnCoaches(destination)
        let picker = dependencies.makeNewTimeViewModel(for: destination)
        let start = try #require(await picker.firstFreeStart())
        picker.select(.free(startsAt: start))

        dependencies.navigation.coachesPath.removeLast()
        let landed = await picker.propose()

        #expect(landed && dependencies.navigation.coachesPath == NavigationPath([session]))
        #expect(page.proposedTime?.proposal.startsAt == start, "the page under it has the proposal")
    }

    /// Marta proposed an hour later for the caller's confirmed session: Accept asks nothing and the session
    /// moves, on its page and in My sessions.
    @Test func theCoachsProposedTimeIsAcceptedOnTheSessionsPageAndTheSessionMoves() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let id = MockCoachFixtures.callerNewTimeBookingID
        let page = dependencies.makeSessionPageViewModel(for: SessionDestination(bookingID: id, role: .booker))
        await page.loadIfStale()
        let card = try #require(page.proposedTime)
        #expect(card.part == .answers && card.title == Copy.proposes("Marta") && card.waitingLine == nil)
        #expect(card.proposal.startsAt == card.currentStart + .hour && !page.actions.contains(.newTime))

        await page.acceptProposal()

        #expect(page.confirmation == nil && page.proposedTime == nil && dependencies.errorCenter.current == nil)
        #expect(page.booking?.startsAt == card.proposal.startsAt && page.booking?.status == .approved)
        #expect(page.calendarDraft?.start == card.proposal.startsAt && page.actions.contains(.newTime))
        #expect(dependencies.myBookings.booking(id: id)?.startsAt == card.proposal.startsAt)
    }

    /// Declined after the question, the session keeps its time and another time can be asked for.
    @Test func theCoachsProposedTimeIsDeclinedAfterTheQuestion() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let id = MockCoachFixtures.callerNewTimeBookingID
        let page = dependencies.makeSessionPageViewModel(for: SessionDestination(bookingID: id, role: .booker))
        await page.loadIfStale()
        let card = try #require(page.proposedTime)

        page.askToDeclineProposal()
        #expect(page.confirmation == .declineProposal && page.proposedTime != nil, "a decline asks first")
        await page.confirm(.declineProposal)

        #expect(page.proposedTime == nil && page.booking?.startsAt == card.currentStart)
        #expect(page.actions.contains(.newTime) && dependencies.errorCenter.current == nil)
        #expect(dependencies.myBookings.booking(id: id)?.proposal == nil)
    }

    /// The coach's side: a new time proposed for a confirmed session from its page reads "Waiting for Mia",
    /// and a client's proposal is the coach's to answer.
    @Test func theCoachProposesFromASessionsPageAndAnswersAClientsProposal() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let mia = SessionDestination(bookingID: MockCoachFixtures.miaSessionID, role: .coach)
        dependencies.navigation.pushOnCoaches(mia)
        let page = dependencies.makeSessionPageViewModel(for: mia)
        await page.loadIfStale()
        let booking = try #require(page.booking)
        #expect(page.role == .coach && page.actions.contains(.newTime))

        let destination = try #require(page.newTimeDestination)
        page.pickNewTime()
        #expect(destination == NewTimeDestination(booking: booking, role: .coach))
        let picker = dependencies.makeNewTimeViewModel(for: destination)
        let start = try #require(await picker.firstFreeStart())
        picker.select(.free(startsAt: start))
        let landed = await picker.propose()

        #expect(landed && dependencies.navigation.coachesPath == NavigationPath([mia]))
        #expect(page.proposedTime?.part == .waits && page.proposedTime?.waitingLine == Copy.waiting(for: "Mia"))
        #expect(page.proposedTime?.proposal.startsAt == start && dependencies.errorCenter.current == nil)

        let felix = SessionDestination(bookingID: MockCoachFixtures.felixSessionID, role: .coach)
        let asked = dependencies.makeSessionPageViewModel(for: felix)
        await asked.loadIfStale()
        let card = try #require(asked.proposedTime)
        #expect(card.part == .answers && card.title == Copy.proposes("Felix"))
        await asked.acceptProposal()
        #expect(asked.booking?.startsAt == card.proposal.startsAt && asked.proposedTime == nil)
        #expect(dependencies.errorCenter.current == nil)
    }

    /// A page is popped only while it stands on top of the path as it stood then.
    @Test func aPageIsPoppedOnlyWhileItStandsOnTop() {
        let navigation = AppNavigation()
        navigation.pushOnCoaches(SessionDestination(bookingID: "session", role: .booker))
        navigation.pushOnCoaches(CoachingDestination.schedule)
        let standing = navigation.coachesPath
        navigation.pushOnCoaches(CoachingDestination.offers)

        let covered = navigation.popCoaches(from: standing)
        #expect(!covered && navigation.coachesPath.count == 3, "another page stands over it")

        navigation.coachesPath.removeLast()
        let popped = navigation.popCoaches(from: standing)
        #expect(popped && navigation.coachesPath.count == 1)
        let again = navigation.popCoaches(from: standing)
        let root = navigation.popCoaches(from: NavigationPath())
        #expect(!again && !root && navigation.coachesPath.count == 1, "nothing that no longer stands, and no root")
    }
}
