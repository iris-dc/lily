import Foundation
import SwiftUI
import Testing
@testable import lily

/// Which starts the page of a session's new time offers, and what a refusal does, through the composition root
/// on the mock world: the starts are the booking's own (its length, its own half hours free, a paused coach's
/// hours counted), and a proposal that meets the other side's leads back to the session's page with that card.
@MainActor
struct AppDependenciesNewTimeMoveTests {
    /// The caller moves their next session by half an hour: the start it has is no new time, and the one half
    /// an hour later is free although the session itself holds it, as it is for nobody else. The proposal for
    /// it lands.
    @Test func aSessionIsMovedByHalfAnHourOverItsOwnTime() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let id = MockCoachFixtures.callerUpcomingBookingID
        let booking = try #require(dependencies.myBookings.booking(id: id))
        let later = booking.startsAt + 30 * .minute
        let fresh = try await dependencies.coachRepository.slots(coachID: booking.coachId,
                                                                 offerID: booking.offer.id,
                                                                 from: CalendarDay(later, in: booking.zone),
                                                                 days: 1)
        #expect(fresh.slots.first { $0.startsAt == later }?.free == false, "nobody else could ask for it")

        let picker = dependencies.makeNewTimeViewModel(for: NewTimeDestination(booking: booking, role: .booker))
        await picker.load()
        let grid = try #require(picker.grid)
        #expect(grid.isFree(later) && !grid.isFree(booking.startsAt))
        picker.select(.free(startsAt: later))
        #expect(picker.selectedStart == later && picker.selectedEnd == later + booking.endsAt.timeIntervalSince(booking.startsAt))

        let landed = await picker.propose()

        #expect(landed && dependencies.errorCenter.current == nil)
        #expect(dependencies.myBookings.booking(id: id)?.proposal?.startsAt == later)
    }

    /// A coach who paused, and whose booked offer is no longer among theirs, still moves a session they have:
    /// the page reads the starts that booking could move to, for the length it was booked with. The starts a
    /// new request picks from read taken for a coach who paused and are refused for an offer that is gone. The
    /// offer goes only once the packs that name it have ended.
    @Test func aPausedCoachWhoseOfferIsGoneStillMovesASessionTheyHave() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let caller = try #require(dependencies.identity.currentUserID)
        _ = try await dependencies.packs.repository.decline(coachID: caller, id: MockCoachFixtures.piotrPackRequestID)
        _ = try await dependencies.packs.repository.close(coachID: caller, id: MockCoachFixtures.miaPackID)
        let own = try await dependencies.myCoachRepository.coach()
        var draft = CoachDraft(coach: try #require(own))
        draft.listed = false
        draft.offers = [.fixture(id: CoachOffer.newID(), name: "Clinic", minutes: 90, euros: 40)]
        _ = try await dependencies.myCoachRepository.save(draft)
        let mia = SessionDestination(bookingID: MockCoachFixtures.miaSessionID, role: .coach)
        dependencies.navigation.pushOnCoaches(mia)
        let page = dependencies.makeSessionPageViewModel(for: mia)
        await page.loadIfStale()
        let destination = try #require(page.newTimeDestination, "a coach who paused may still move a session")
        dependencies.navigation.pushOnCoaches(destination)

        let picker = dependencies.makeNewTimeViewModel(for: destination)
        let start = try #require(await picker.firstFreeStart(), "their hours count for the sessions they have")
        picker.select(.free(startsAt: start))
        let landed = await picker.propose()

        #expect(landed && dependencies.errorCenter.current == nil && picker.state != .failed)
        let proposal = try #require(page.proposedTime?.proposal)
        #expect(proposal.startsAt == start && proposal.endsAt == start + .hour, "the session keeps the hour it was booked for")
    }

    /// Aylin proposed another time while the caller was picking one: the caller's proposal is refused and
    /// reported, the page of starts is left, since it has nothing more to offer, and the session's page shows
    /// her card at once, with the answers and no second "New time".
    @Test func aProposalThatMeetsTheOtherSidesLeadsBackToTheSessionsPageWithItsCard() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let world = try #require(dependencies.bookingRepository as? MockCoachRepository)
        let id = MockCoachFixtures.callerUpcomingBookingID
        let session = SessionDestination(bookingID: id, role: .booker)
        dependencies.navigation.pushOnCoaches(session)
        let page = dependencies.makeSessionPageViewModel(for: session)
        await page.loadIfStale()
        let destination = try #require(page.newTimeDestination)
        page.pickNewTime()
        let picker = dependencies.makeNewTimeViewModel(for: destination)
        let start = try #require(await picker.firstFreeStart())
        picker.select(.free(startsAt: start))
        let stored = try #require(world.storedBookings[id])
        let hers = stored.startsAt + .day
        world.storedBookings[id] = stored.proposing(.fixture(startsAt: hers, for: stored, by: .coach, createdAt: Date.now))

        let landed = await picker.propose()

        #expect(!landed && picker.hasLeft && dependencies.errorCenter.current?.error == .proposalExists)
        #expect(dependencies.navigation.coachesPath == NavigationPath([session]), "the page of starts is left")
        let card = try #require(page.proposedTime, "her card stands on the session's page before any read")
        #expect(card.part == .answers && card.proposal.startsAt == hers && !page.actions.contains(.newTime))
    }
}
