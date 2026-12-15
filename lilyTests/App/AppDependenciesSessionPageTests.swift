import Foundation
import SwiftUI
import Testing
@testable import lily

/// A session's own page through the composition root, on the mock world: what it opens on, what it offers each
/// side, the writes it sends, and how a notice reaches it.
@MainActor
struct AppDependenciesSessionPageTests {
    /// The caller's confirmed session is drawn from their bookings before any read, offers the three actions and
    /// its cancel, and once called off keeps the conversation alone; My sessions follows without a read.
    @Test func aConfirmedSessionOpensOnTheCallersBookingsAndIsCalledOffFromItsPage() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let id = MockCoachFixtures.callerUpcomingBookingID
        #expect(SessionsAgenda(bookings: dependencies.myBookings.bookings, now: .now).next?.id == id)

        let page = dependencies.makeSessionPageViewModel(for: SessionDestination(bookingID: id, role: .booker))
        let held = try #require(page.booking, "the caller's bookings hold what they booked")
        #expect(page.phase == .arrived && held.id == id)

        await page.loadIfStale()
        #expect(page.role == .booker && page.actions == [.message, .directions, .calendar, .newTime])
        #expect(page.steps.map(\.kind) == [.requested, .confirmed, .reminder])
        #expect(page.cancel == .session && !page.offersAnswer)
        #expect(page.calendarDraft == held.calendarDraft(for: .booker))

        page.askToCancel()
        #expect(page.confirmation == .cancelSession && page.booking?.status == .approved, "a session asks first")
        await page.confirm(.cancelSession)

        #expect(page.booking?.status == .cancelled && page.actions == [.message] && page.cancel == nil)
        #expect(page.steps.last?.kind == .ended(.cancelled(by: .booker)))
        #expect(dependencies.myBookings.booking(id: id)?.status == .cancelled)
        let next = SessionsAgenda(bookings: dependencies.myBookings.bookings, now: .now).next
        #expect(next?.id == MockCoachFixtures.callerNewTimeBookingID, "the confirmed session after it comes first now")
        #expect(dependencies.errorCenter.current == nil)
    }

    /// A request waits for its coach, opens the one conversation the two have, and is withdrawn after its
    /// question, which leaves its card in that conversation.
    @Test func aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let request = try #require(dependencies.myBookings.booking(id: MockCoachFixtures.callerPendingBookingID))
        let page = dependencies.makeSessionPageViewModel(for: SessionDestination(booking: request, role: .booker))
        await page.loadIfStale()
        #expect(page.steps.map(\.kind) == [.requested, .awaitingAnswer] && page.cancel == .request)
        #expect(page.booking?.note == MockCoachFixtures.callerPendingNote)

        await page.message()
        #expect(dependencies.navigation.coachesPath.count == 1, "the conversation is pushed on the tab's path")
        let conversation = try #require(await dependencies.makeConversationStarter().start(with: MockCoachFixtures.martaID))
        let messenger = dependencies.makeSessionMessenger()
        #expect(messenger.offersChat(for: request, as: .booker))
        #expect(await messenger.conversation(for: request, as: .booker)?.id == conversation.id, "as a card's circle opens it")

        page.askToCancel()
        #expect(page.confirmation == .cancelRequest && page.booking?.status == .pending, "a request asks first too")
        await page.confirm(.cancelRequest)
        #expect(page.booking?.status == .cancelled)
        #expect(page.steps.last?.kind == .ended(.cancelled(by: .booker)) && dependencies.errorCenter.current == nil)
    }

    /// A coach's notice opens the session over the Coaching pane. Opened by its id alone, the page waits for its
    /// read, then offers the two answers; the approval takes the page.
    @Test func aCoachsNoticeOpensTheRequestsPageWhereItIsAnswered() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let id = MockCoachFixtures.piotrRequestID
        let destination = SessionDestination(bookingID: id, role: .coach)

        await dependencies.bookingNotices.open(for: .coach, bookingID: id, from: "a notification")
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .coaching)
        #expect(dependencies.navigation.coachesPath == NavigationPath([destination]))

        let page = dependencies.makeSessionPageViewModel(for: destination)
        #expect(page.phase == .waiting, "the caller's own bookings do not hold a session they coach")
        await page.loadIfStale()
        #expect(page.phase == .arrived && page.role == .coach && page.offersAnswer && page.cancel == nil)
        #expect(page.booking?.note == MockCoachFixtures.piotrRequestNote)
        #expect(page.steps.map(\.kind) == [.requested, .awaitingAnswer])

        await page.approve()
        #expect(page.booking?.status == .approved && !page.offersAnswer && page.cancel == .session)
        #expect(page.steps.map(\.kind).starts(with: [.requested, .confirmed]))
        #expect(dependencies.errorCenter.current == nil)
    }

    /// A booking the caller is no party to is not theirs to see: the page says it is no longer available.
    @Test func aBookingOfOtherPeopleIsGone() async {
        let dependencies = await makeSignedInMockDependencies()
        let page = dependencies.makeSessionPageViewModel(for: SessionDestination(bookingID: "nobody-s", role: .booker))
        #expect(page.phase == .waiting)

        await page.loadIfStale()

        #expect(page.phase == .gone && dependencies.errorCenter.current == nil)
    }
}
