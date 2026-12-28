import Foundation

/// Identifiers of the coaches screens; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The Coaches root: its segmented picker (drawn once there is more than one segment) and Find's search field.
    static let coachesSegment = "coaches-segment"
    static let coachesSearch = "coaches-search"
    /// The toolbar button that opens Find's filter.
    static let coachesFilter = "coaches-filter"
    /// The way into coaching oneself on Find: the card's start, or the quiet row under the list once put away.
    static let coachBecome = "coach-become"
    /// The filter sheet: "Any sport" (the sport chips are the shared `filterType(_:)`), the three sliders, "Any day"
    /// and the submit that says how many coaches match.
    static let coachFilterSportAny = "coach-filter-sport-any"
    static let coachFilterDistance = "coach-filter-distance"
    static let coachFilterPrice = "coach-filter-price"
    static let coachFilterRating = "coach-filter-rating"
    static let coachFilterDayAny = "coach-filter-day-any"
    static let coachFilterSubmit = "coach-filter-submit"
    /// A coach's page: the stats row, the prices card, the map, the reviews section with its way to every review,
    /// and the pinned bar's two actions.
    static let coachStats = "coach-stats"
    static let coachPrices = "coach-prices"
    static let coachMap = "coach-map"
    static let coachReviews = "coach-reviews"
    static let coachReviewsSeeAll = "coach-reviews-see-all"
    static let coachReviewsRetry = "coach-reviews-retry"
    static let coachActionChat = "coach-action-chat"
    static let coachActionBook = "coach-action-book"

    /// The schedule page: the offer control, the week header's two arrows, the grid, and the pinned bar's chosen
    /// slot and Continue.
    static let coachScheduleOffer = "coach-schedule-offer"
    static let coachWeekPrevious = "coach-week-previous"
    static let coachWeekNext = "coach-week-next"
    static let coachWeekTitle = "coach-week-title"
    static let coachWeekGrid = "coach-week-grid"
    static let coachScheduleSelection = "coach-schedule-selection"
    static let coachScheduleContinue = "coach-schedule-continue"
    /// The request sheet: the summary card, the note and the submit.
    static let coachRequestSummary = "coach-request-summary"
    static let coachRequestNote = "coach-request-note"
    static let coachRequestSubmit = "coach-request-submit"
    /// My sessions: its sections.
    static let sessionsWaiting = "sessions-waiting"
    static let sessionsUpcoming = "sessions-upcoming"
    static let sessionsCalledOff = "sessions-called-off"
    static let sessionsPast = "sessions-past"

    /// Becoming a coach: the final step's button, the about fields, the area's search field and its map row.
    static let coachWizardSubmit = "coach-wizard-submit"
    static let coachName = "coach-name"
    static let coachHeadline = "coach-headline"
    static let coachAbout = "coach-about"
    static let coachPlaceName = "coach-place-name"
    static let coachPlaceMap = "coach-place-map"
    /// The offers list and the offer's editor.
    static let coachOfferAdd = "coach-offer-add"
    static let coachOfferName = "coach-offer-name"
    static let coachOfferLength = "coach-offer-length"
    static let coachOfferLengthValue = "coach-offer-length-value"
    static let coachOfferPrice = "coach-offer-price"
    static let coachOfferPriceCurrency = "coach-offer-price-currency"
    static let coachOfferSave = "coach-offer-save"
    static let coachOfferDelete = "coach-offer-delete"
    /// General availability: the rules list and a rule's editor.
    static let coachRules = "coach-rules"
    static let coachRuleAdd = "coach-rule-add"
    static let coachRuleFrom = "coach-rule-from"
    static let coachRuleTo = "coach-rule-to"
    static let coachRuleSave = "coach-rule-save"
    static let coachRuleDelete = "coach-rule-delete"
    /// The Coaching pane: its sections, the stats line and the three link rows.
    static let coachingRequests = "coaching-requests"
    static let coachingNoRequests = "coaching-no-requests"
    static let coachingThisWeek = "coaching-this-week"
    static let coachingLater = "coaching-later"
    static let coachingStats = "coaching-stats"
    static let coachingSchedule = "coaching-schedule"
    static let coachingOffers = "coaching-offers"
    static let coachingProfile = "coaching-profile"
    /// The coach's schedule page: the grid of their own hours and the reset in a changed day's menu.
    static let coachHoursGrid = "coach-hours-grid"
    static let coachDayReset = "coach-day-reset"
    /// The coach profile page: the switch, the way to the public page and the save.
    static let coachProfileListed = "coach-profile-listed"
    static let coachProfileViewPage = "coach-profile-view-page"
    static let coachProfileSave = "coach-profile-save"

    /// One row per offer in the coach's own list, e.g. `coach-offer-row-63616c6c-0000-4000-8000-000000000001`.
    static func coachOfferRow(_ id: String) -> String {
        "coach-offer-row-\(id)"
    }

    /// One row per rule of general availability, by its place in the list.
    static func coachRuleRow(_ index: Int) -> String {
        "coach-rule-row-\(index)"
    }

    /// One chip per weekday in a rule's editor, by ISO number.
    static func coachRuleDay(_ day: Int) -> String {
        "coach-rule-day-\(day)"
    }

    /// One card per request on the Coaching pane, with its actions.
    static func coachingRequest(_ id: String) -> String {
        "coaching-request-\(id)"
    }

    static func coachingApprove(_ id: String) -> String {
        "coaching-approve-\(id)"
    }

    static func coachingDecline(_ id: String) -> String {
        "coaching-decline-\(id)"
    }

    static func coachingChat(_ id: String) -> String {
        "coaching-chat-\(id)"
    }

    /// One card per confirmed session on the Coaching pane, with its cancel.
    static func coachingSession(_ id: String) -> String {
        "coaching-session-\(id)"
    }

    static func coachingCancel(_ id: String) -> String {
        "coaching-cancel-\(id)"
    }

    /// One cell per half hour on the coach's own grid, by its column (0 is the week's first day) and its time of
    /// day: `coach-hours-open-1-1800`, `-closed-`, `-booked-`, `-requested-` or `-proposed-`.
    static func coachHours(_ cell: CoachHoursCell, day: Int, time: String) -> String {
        "coach-hours-\(cell.rawValue)-\(day)-\(time.filter(\.isNumber))"
    }

    /// What a cell of the coach's own grid holds, as its identifier names it.
    enum CoachHoursCell: String {
        case open, closed, booked, requested, proposed
    }

    /// The mark of the hours the coach's own grid leaves out, by the first time it skips: `coach-hours-gap-0600`.
    static func coachHoursGap(_ time: ClockTime) -> String {
        "coach-hours-gap-\(time.wireText.filter(\.isNumber))"
    }

    /// One date per column over the coach's own grid; a changed day's opens its menu.
    static func coachDay(_ day: Int) -> String {
        "coach-day-\(day)"
    }

    /// One entry per offer in the schedule page's offer menu.
    static func coachScheduleOffer(_ id: String) -> String {
        "coach-schedule-offer-\(id)"
    }

    /// One cell per start on the week grid, by its column (0 is the week's first day) and its time of day:
    /// `coach-slot-free-1-1800` for a start that can be chosen, `coach-slot-taken-1-1800` for one that cannot.
    static func coachSlot(day: Int, time: String, isFree: Bool) -> String {
        "coach-slot-\(isFree ? "free" : "taken")-\(day)-\(time.filter(\.isNumber))"
    }

    /// One card per booking in My sessions, with the actions it may carry.
    static func sessionRow(_ id: String) -> String {
        "session-row-\(id)"
    }

    static func sessionOpen(_ id: String) -> String {
        "session-open-\(id)"
    }

    static func sessionCancel(_ id: String) -> String {
        "session-cancel-\(id)"
    }

    static func sessionRate(_ id: String) -> String {
        "session-rate-\(id)"
    }

    /// One card per coach on Find, e.g. `coach-row-mock-coach-marta`.
    static func coachRow(_ id: String) -> String {
        "coach-row-\(id)"
    }

    /// One chip per weekday in the filter, by ISO number, e.g. `coach-filter-day-1` for Monday.
    static func coachFilterDay(_ day: Int) -> String {
        "coach-filter-day-\(day)"
    }

    /// One row per offer on a coach's page, e.g. `coach-offer-6d617274-0000-4000-8000-000000000001`.
    static func coachOffer(_ id: String) -> String {
        "coach-offer-\(id)"
    }

    /// One card per review, on a coach's page and on the list of all of them.
    static func coachReview(_ id: String) -> String {
        "coach-review-\(id)"
    }

    /// The review sheet: the sheet itself, a star of the input, a quick tag, the text, the post and "Not now";
    /// and on a coach's page the way to it.
    static let coachReviewSheet = "coach-review-sheet"
    static func coachReviewStar(_ stars: Int) -> String {
        "coach-review-star-\(stars)"
    }

    static func coachReviewTag(_ tag: ReviewTag) -> String {
        "coach-review-tag-\(tag.wireName)"
    }

    static let coachReviewText = "coach-review-text"
    static let coachReviewPost = "coach-review-post"
    static let coachReviewNotNow = "coach-review-not-now"
    static let coachWriteReview = "coach-write-review"
    /// "Report" in a review card's menu.
    static let coachReviewReport = "coach-review-report"
    /// The request card in a conversation.
    static func bookingRequestCard(_ messageID: String) -> String {
        "booking-request-\(messageID)"
    }
}
