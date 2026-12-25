import Foundation
import Testing
@testable import lily

/// The coaches configuration: the backend's knobs as the plan states them, the routes, the flag and the launch
/// argument, and the copy of every refusal.
struct CoachesConfigTests {
    @Test func theLimitsMirrorTheBackendsKnobs() {
        let knobs = AppConfig.Coaches.self
        #expect(knobs.offersRange == 1...6 && knobs.typesRange == 1...3 && knobs.slotStepMinutes == 30)
        #expect(knobs.minLead == 3600 && knobs.bookingHorizon == 60 * 86_400 && knobs.listLimit == 50)
        #expect(knobs.reviewsPageSize == 20 && knobs.reviewWindow == 90 * 86_400 && knobs.maxPendingPerBooker == 10)
        #expect(knobs.bookingsLookback == 90 * 86_400 && knobs.maxWeeklyRules == 14 && knobs.maxOverrideIntervals == 6)
        #expect(knobs.headlineLength == 1...80 && knobs.aboutMaxLength == 1000 && knobs.noteMaxLength == 500)
        #expect(knobs.offerMinutesRange == 15...240 && knobs.offerMinutesStep == 15 && knobs.starsRange == 1...5)
        #expect(knobs.maxReviewTags == 4 && knobs.reviewTextMaxLength == 600 && knobs.daysPerRequestRange == 1...14)
        #expect(knobs.weekLength == 7 && knobs.weekdays == 1...7 && knobs.locationNameMaxLength == 120)
        #expect(knobs.offerMinutesRange.contains(knobs.defaultOfferMinutes) && knobs.offerNameLength == 1...60)
    }

    @Test func theRoutesAreThePlans() {
        let paths = AppConfig.API.Paths.self
        #expect(paths.coaches == "/api/coaches" && paths.coach(id: "c") == "/api/coaches/c")
        #expect(paths.coachSlots(id: "c") == "/api/coaches/c/slots" && paths.coachReviews(id: "c") == "/api/coaches/c/reviews")
        #expect(paths.coachBookings(id: "c") == "/api/coaches/c/bookings")
        #expect(paths.myCoach == "/api/me/coach" && paths.myCoachSchedule == "/api/me/coach/schedule")
        #expect(paths.myCoachOverride(date: "2026-12-09") == "/api/me/coach/overrides/2026-12-09")
        #expect(paths.myBookings == "/api/me/bookings" && paths.booking(id: "b") == "/api/bookings/b")
        #expect(paths.bookingApprove(id: "b") == "/api/bookings/b/approve")
        #expect(paths.bookingDecline(id: "b") == "/api/bookings/b/decline")
        #expect(paths.bookingCancel(id: "b") == "/api/bookings/b/cancel")
        #expect(paths.bookingReview(id: "b") == "/api/bookings/b/review")
        let query = AppConfig.API.Query.self
        #expect(query.offerID == "offerId" && query.from == "from" && query.days == "days" && query.role == "role")
    }

    /// The UI tests mirror the launch argument's literal; the snapshot's name is a file name on the device.
    @Test func theFlagTheLaunchArgumentAndTheSnapshotName() {
        #expect(AppConfig.FeatureFlags.coaches)
        #expect(AppConfig.LaunchArguments.mockCoach == "-mock-coach")
        #expect(AppConfig.Lists.myCoachSnapshot == "coach-mine")
        #expect(LogCategory.allCases.contains(.coaches))
    }

    /// Pinned so a change to the refusal copy is a deliberate diff.
    @Test func bookingRefusalsHaveTheirOwnCopy() {
        let message = { (error: AppError) in ErrorMessageMapper.message(for: error) }
        #expect(message(.slotUnavailable).title == "That time is taken" && message(.cannotBookSelf).title == "That's you")
        let limit = "You can have at most 10 requests waiting. Cancel one, or wait for a coach to answer."
        #expect(message(.bookingLimit).body == limit)
        #expect(message(.bookingAlreadyRequested).title == "Request already sent")
        #expect(message(.bookingAlreadyRequested).body.hasSuffix("You'll find it under My sessions."))
        #expect(message(.bookingNotPending).title == "Already answered" && message(.bookingStarted).title == "Too late for that")
        #expect(message(.notYourBooking).title == "Not your booking")
        #expect(message(.reviewNotAllowed).body == "A confirmed session can be reviewed once it has ended, for 90 days.")
        #expect(message(.coachNotFound).title == "Coach not found" && message(.offerNotFound).title == "Session not on offer")
        #expect(message(.unknown) == ErrorMessageMapper.unknownMessage, "the generic copy still answers the unknown")
    }

    /// `BOOKING_NOT_ACTIVE` answers a cancel, a new time, the answer to one and the notes (of a booking that
    /// was declined, cancelled or expired, and of a session whose booker's account is gone): its words name
    /// none of those writes and none of those reasons, so they are true under each.
    @Test func aBookingThatIsNoLongerActiveSaysSoWhateverWasTried() {
        let message = ErrorMessageMapper.message(for: .bookingNotActive)
        #expect(message.title == "No longer active")
        #expect(message.body == "Nothing more can be changed about this booking.")
        for word in ["cancel", "declined", "expired", "notes", "time"] {
            #expect(!"\(message.title) \(message.body)".localizedCaseInsensitiveContains(word), "\(word)")
        }
        let refusal = APIError.http(status: 409, body: APIErrorBody(code: "BOOKING_NOT_ACTIVE", message: "m"))
        #expect(refusal.appError(fallback: .bookingActionFailed) == .bookingNotActive)
    }

    /// The refusals of a new time and of the notes have words of their own, and the codes that carry them.
    @Test func aNewTimeAndTheNotesHaveTheirOwnRefusalCopy() {
        let message = { (error: AppError) in ErrorMessageMapper.message(for: error) }
        #expect(message(.proposalExists).title == "A new time is already waiting")
        #expect(message(.proposalExists).body == "It has to be answered or withdrawn before another time is proposed.")
        #expect(message(.proposalNotFound).title == "No new time to answer")
        #expect(message(.proposalNotFound).body == "The proposed time was withdrawn or has passed.")
        #expect(message(.bookingNotEnded).title == "Not over yet")
        #expect(message(.bookingNotEnded).body == "Notes can be written once the session has ended.")
        let codes: [(code: String, expected: AppError)] = [("PROPOSAL_EXISTS", .proposalExists),
                                                           ("PROPOSAL_NOT_FOUND", .proposalNotFound),
                                                           ("BOOKING_NOT_ENDED", .bookingNotEnded)]
        for (code, expected) in codes {
            let refusal = APIError.http(status: 409, body: APIErrorBody(code: code, message: "m"))
            #expect(refusal.appError(fallback: .bookingActionFailed) == expected, "\(code)")
        }
    }

    /// The transport's failures share the session's arm of the mapper and still read their own words.
    @Test func theTransportsFailuresKeepTheirCopyBehindTheSessionsArm() {
        let message = { (error: AppError) in ErrorMessageMapper.message(for: error) }
        #expect(message(.network).title == "You're offline" && message(.requestTooLarge).title == "Couldn't send that")
        #expect(message(.rateLimited(retryAfter: nil)).title == "Slow down a moment")
        #expect(message(.sessionExpired).title == "Session expired" && message(.invalidCredentials).title == "Check your details")
    }

    /// What changed under the caller has its own words, and a day's cap is not "a few seconds".
    @Test func anOfferThatChangedAndAReviewThatWentHaveTheirOwnCopy() {
        let message = { (error: AppError) in ErrorMessageMapper.message(for: error) }
        #expect(message(.offerChanged).title == "This offer has changed")
        #expect(message(.offerChanged).body == "The coach changed its length or price. Check it and ask again.")
        #expect(message(.reviewNotFound).title == "Review not found")
        #expect(message(.rateLimited(retryAfter: 5400)).body
            == "You've done this as often as you can for now. Try again in about 2 hours.")
        #expect(message(.rateLimited(retryAfter: 30)).body == "Too many requests. Try again in a few seconds.")
        #expect(APIError.http(status: 409, body: APIErrorBody(code: "OFFER_CHANGED", message: "m"))
            .appError(fallback: .bookingRequestFailed) == .offerChanged)
        #expect(APIError.http(status: 404, body: APIErrorBody(code: "REVIEW_NOT_FOUND", message: "m"))
            .appError(fallback: .reportFailed) == .reviewNotFound)
        #expect(AppConfig.Coaches.maxRequestsPerDay == 20 && AppConfig.Coaches.requestRetention == 7 * .day)
    }

    /// A coach is listed under a name: the save the backend refuses for want of one has a case and words of its own.
    @Test func aSaveRefusedForWantOfANameHasItsOwnCodeAndCopy() throws {
        let body = try JSONDecoder().decode(APIErrorBody.self, from: Data(ContractSamples.displayNameRequiredRefusal.utf8))
        let refusal = APIError.http(status: 409, body: body)
        #expect(refusal.appError(fallback: .coachUpdateFailed) == .displayNameRequired)
        let message = ErrorMessageMapper.message(for: .displayNameRequired)
        #expect(message.title == "Your name is missing")
        #expect(message.body == "Coaches are listed under their name. Add yours and save again.")
    }

    /// A review is reported under `review` and `<coachId>/<reviewId>`, without a room.
    @Test func aReviewsReportNamesTheCoachAndTheReview() throws {
        let review = CoachReview.fixture(id: "01ARYZ6S41TSV4RRFFQ69G5FAV", coachId: "sub-9")
        let payload = ReportPayload(target: .review(review), reason: .inappropriate, comment: " Rude ")
        let body = try ContractSamples.jsonObject(of: payload)
        #expect(Set(body.keys) == ["targetType", "targetId", "reason", "comment"])
        #expect(body["targetType"] as? String == "review" && body["targetId"] as? String == "sub-9/01ARYZ6S41TSV4RRFFQ69G5FAV")
        #expect(ReportTarget.review(review).logCategory == .coaches && ReportTarget.group(id: "g").logCategory == .groups)
    }

    /// The fallbacks say what failed, so a 500 on one route never reads like another's.
    @Test func everyFallbackNamesItsRoute() {
        let fallbacks: [AppError] = [.coachesUnavailable, .bookingsUnavailable, .bookingRequestFailed, .bookingActionFailed,
                                     .reviewFailed, .coachUpdateFailed, .scheduleUnavailable, .availabilityUpdateFailed]
        let titles = fallbacks.map { ErrorMessageMapper.message(for: $0).title }
        #expect(titles == ["Coaches unavailable", "Sessions unavailable", "Couldn't send your request",
                           "Couldn't update the booking", "Couldn't post your review", "Couldn't save your coach profile",
                           "Couldn't load your schedule", "Couldn't save your hours"])
        #expect(Set(titles).count == titles.count)
    }

    /// What `WriteGate` logs at warning: the refusals a booking's own state earns, never a fault.
    @Test func bookingRefusalsAreExpectedAndFaultsAreNot() {
        for refusal in [AppError.bookingNotPending, .bookingStarted, .bookingNotActive, .reviewNotAllowed, .proposalExists,
                        .proposalNotFound, .bookingNotEnded] {
            #expect(refusal.isBookingRefusal && refusal.saysTheBookingMoved, "\(refusal)")
        }
        for refusal in [AppError.bookingNotFound, .notYourBooking, .slotUnavailable, .bookingLimit, .cannotBookSelf] {
            #expect(refusal.isBookingRefusal && !refusal.saysTheBookingMoved, "\(refusal)")
        }
        for fault in [AppError.network, .bookingActionFailed, .bookingRequestFailed, .reviewFailed, .unknown] {
            #expect(!fault.isBookingRefusal, "\(fault)")
        }
    }
}
