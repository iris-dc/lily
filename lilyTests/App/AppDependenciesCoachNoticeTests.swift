import Foundation
import SwiftUI
import Testing
@testable import lily

/// Reviews and booking notices through the composition root, on the mock world: the prompt's launch argument, a
/// review posted through the factories, the inbox's notices and where they lead, the request card of a
/// conversation, and what a live notice makes stale.
@MainActor
struct AppDependenciesCoachNoticeTests {
    /// A mock run raises the prompt only when the launch asks for it, so no other walk meets a sheet.
    @Test func theMockRaisesThePromptOnlyWhenAskedTo() async {
        let plain = await makeSignedInMockDependencies()
        await plain.myBookings.loadIfStale()
        #expect(plain.myBookings.bookings.first { $0.canReview }?.id == MockCoachFixtures.callerFinishedBookingID)
        #expect(plain.reviewPrompt.candidateID == nil)

        let asked = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockReviewPrompt])
        await asked.myBookings.loadIfStale()
        #expect(asked.reviewPrompt.candidateID == MockCoachFixtures.callerFinishedBookingID)

        let remote = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())
        #expect(remote.coachRepositories.raisesReviewPrompt, "against the backend the prompt is always on")
    }

    /// "Rate", "Write a review" and the prompt open one sheet; a review posted there shows on the coach's page,
    /// in the list of all reviews and in My sessions.
    @Test func aReviewPostedThroughTheSheetShowsOnTheCoachsPage() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let page = dependencies.makeCoachPageViewModel(for: CoachDestination(id: MockCoachFixtures.martaID))
        await page.load()
        let before = try #require(page.coach?.rating)
        let session = try #require(page.sessionToReview)
        #expect(session.id == MockCoachFixtures.callerFinishedBookingID)
        let all = dependencies.makeCoachReviewsViewModel(for: try #require(page.reviewsDestination))

        dependencies.reviewPrompt.open(session)
        #expect(dependencies.reviewPrompt.presented == session)
        let review = dependencies.makeCoachReviewViewModel(for: session)
        review.rate(4)
        review.toggle(.punctual)
        review.text = "On time and to the point."
        await review.post()
        #expect(review.isDone && dependencies.errorCenter.current == nil)

        await page.load()
        let after = try #require(page.coach?.rating)
        #expect(after.count == before.count + 1 && after.distribution[3] == before.distribution[3] + 1)
        let posted = try #require(page.shownReviews.first)
        #expect(posted.stars == 4 && posted.text == "On time and to the point." && posted.tags == [.punctual])
        #expect(!page.canReport(posted), "the caller's own review offers no report")
        #expect(page.canReport(try #require(page.shownReviews.last)))
        #expect(page.sessionToReview == nil && !dependencies.myBookings.bookings.contains { $0.canReview })

        await all.refreshIfStale()
        #expect(all.coach.rating == after && all.reviews.first == posted)
    }

    /// A report of a review goes out under `review`, and one of a review that is gone is told as such.
    @Test func aReviewIsReportedThroughTheExistingFlow() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let reviews = try await dependencies.coachRepository.reviews(coachID: MockCoachFixtures.martaID, cursor: nil)
        let target = ReportTarget.review(try #require(reviews.items.first))
        let report = dependencies.makeReportViewModel(for: target, title: AppBranding.Coaches.Review.report)
        report.reason = .spam
        await report.submit()
        #expect(report.isSubmitted && dependencies.errorCenter.current == nil)

        let gone = ReportTarget.review(.fixture(id: "gone", coachId: MockCoachFixtures.martaID))
        let late = dependencies.makeReportViewModel(for: gone, title: AppBranding.Coaches.Review.report)
        late.reason = .spam
        await late.submit()
        #expect(!late.isSubmitted && dependencies.errorCenter.current?.error == .reviewNotFound)
    }

    /// A coach's mock inbox holds one notice of each kind; the request's opens Coaching, a booker's My sessions.
    @Test func theInboxNoticesOpenTheirPanes() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let inbox = dependencies.makeInboxViewModel()
        await inbox.appear()
        let notices = dependencies.inbox.items.filter { $0.booking != nil }
        #expect(Set(notices.map(\.kind)) == [.bookingRequested, .bookingApproved, .bookingDeclined, .bookingCancelled,
                                             .bookingReminder])
        let request = try #require(notices.first { $0.kind == .bookingRequested })
        #expect(request.booking?.bookingId == MockCoachFixtures.piotrRequestID && request.booking?.recipientRole == .coach)
        #expect(request.caption == "Piotr asks for Lesson")
        let version = dependencies.coachChanges.version

        await inbox.openBooking(for: request)
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .coaching)
        #expect(dependencies.coachChanges.version > version && dependencies.myCoach.isCoach)

        await inbox.openBooking(for: try #require(notices.first { $0.kind == .bookingApproved }))
        #expect(dependencies.navigation.coachesSegment == .mySessions)
    }

    /// A notice that arrives live makes everything of coaches stale; any other item leaves it alone.
    @Test func aLiveBookingNoticeMarksTheCoachesListsStale() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let version = dependencies.coachChanges.version
        let notice = try ContractSamples.decode(InboxItem.self, from: ContractSamples.inboxBookingApproved)

        dependencies.inbox.apply(try ContractSamples.decode(InboxItem.self, from: ContractSamples.inboxReminder))
        #expect(dependencies.coachChanges.version == version)
        dependencies.inbox.apply(notice)
        #expect(dependencies.coachChanges.version == version + 1)
    }

    /// The conversation with a coach the caller asked carries the request as a row, sent as the caller with the
    /// note as its text; a request made in the run joins it; a tapped booking notification lands on its pane.
    @Test func aConversationCarriesTheRequestAndANotificationOpensItsPane() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let caller = try #require(dependencies.identity.currentUserID)
        let starter = dependencies.makeConversationStarter()
        let conversation = try #require(await starter.start(with: MockCoachFixtures.martaID))
        let thread = try await dependencies.chatRepository.newest(groupID: conversation.id).items
        #expect(thread.map(\.sentAt) == thread.map(\.sentAt).sorted(), "a room's rows run forward in time")
        let rows = thread.filter { $0.booking != nil }
        #expect(rows.count == 2, "the finished session's request and the one that waits")
        let waiting = try #require(rows.last)
        #expect(waiting.kind == .bookingRequested && waiting.senderUserId == caller)
        #expect(waiting.booking?.bookingId == MockCoachFixtures.callerPendingBookingID)
        #expect(waiting.text == MockCoachFixtures.callerPendingNote && waiting.booking?.offerName == "Private lesson")

        let lena = try await dependencies.coachRepository.coach(id: MockCoachFixtures.lenaID)
        let offer = try #require(lena.offers.first)
        let asked = BookingRequest(coachID: lena.id, offer: offer, startsAt: try #require(lena.nextFreeAt))
        _ = try #require(await dependencies.bookingWriter.request(asked))
        let withLena = try #require(await starter.start(with: lena.id))
        let page = try await dependencies.chatRepository.newest(groupID: withLena.id)
        #expect(page.items.last?.booking?.bookingId == asked.clientBookingId)
        #expect(try await dependencies.chatRepository.newest(groupID: withLena.id).items.filter { $0.booking != nil }.count == 1)

        dependencies.pushCoordinator.handleTap(.booking(id: asked.clientBookingId, role: .booker))
        await dependencies.pushCoordinator.openPendingTap()
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .mySessions)
    }
}
