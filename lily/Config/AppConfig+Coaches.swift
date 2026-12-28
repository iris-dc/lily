import Foundation

nonisolated extension AppConfig {
    /// Coaches: the limits mirrored from the backend's `coaches.*` knobs and request constraints, so a profile, a
    /// booking request or a review that passes here never earns a 400, and the mock judges by the same numbers.
    enum Coaches {
        static let headlineLength = 1...80
        static let aboutMaxLength = 1000
        /// A coach's place is named like an event's, and held to the same length.
        static let locationNameMaxLength = Events.Creation.locationNameMaxLength
        /// The sports a coach may name (`max-types`).
        static let typesRange = 1...3
        /// The offers a coach may list (`max-offers`).
        static let offersRange = 1...6
        static let offerNameLength = 1...60
        /// A session's length, set in steps of `offerMinutesStep`.
        static let offerMinutesRange = 15...240
        static let offerMinutesStep = 15
        /// The length a new offer proposes.
        static let defaultOfferMinutes = 60
        /// The grid of start times and of the half hours a request holds (`slot-step`).
        static let slotStepMinutes = 30
        /// A start sooner than this is not free (`min-lead`).
        static let minLead: TimeInterval = .hour
        /// A start further ahead than this is not free, and no date beyond it takes an override (`booking-horizon`).
        static let bookingHorizon: TimeInterval = 60 * .day
        /// The most coaches one list answer carries (`list-limit`).
        static let listLimit = 50
        static let reviewsPageSize = 20
        /// How far a list card's next free start may trail a booking just made (Laurel's
        /// `coaches.next-free-hint-ttl`): for that long the start a coach's page read stands on the card.
        static let nextFreeHintLifetime: TimeInterval = .minute
        /// How long after a session's end its booker may review it (`review-window`).
        static let reviewWindow: TimeInterval = 90 * .day
        /// The requests one person may have waiting for an answer at once (`max-pending-per-booker`).
        static let maxPendingPerBooker = 10
        /// The requests one person may make within a day, whatever became of them (`max-requests-per-day`).
        static let maxRequestsPerDay = 20
        /// The new times one side may propose for one booking within a day, whatever became of them
        /// (`max-proposals-per-day`); the next is a 429 that names the wait.
        static let maxProposalsPerDay = 3
        /// How many pages of reviews one ask follows while a page brings no review and names a next one: the
        /// backend leaves out a person's earlier reviews of the coach after it has read them.
        static let reviewPagesPerAsk = 3
        /// How long a request that was declined, or withdrawn before an answer, stays on the lists
        /// (`request-retention`).
        static let requestRetention: TimeInterval = 7 * .day
        /// How far back `GET /api/me/bookings` reaches (`bookings-lookback`).
        static let bookingsLookback: TimeInterval = 90 * .day
        static let maxWeeklyRules = 14
        static let maxOverrideIntervals = 6
        static let noteMaxLength = 500
        static let starsRange = 1...5
        static let maxReviewTags = 4
        static let reviewTextMaxLength = 600
        /// The days one slots or schedule request may ask for.
        static let daysPerRequestRange = 1...14
        /// The days a week grid shows and asks for.
        static let weekLength = 7
        /// ISO weekdays, Monday first, as `WeeklyHours.days` and `Coach.availableDays` carry them.
        static let weekdays = 1...7
        /// The newest reviews a coach's page shows before "See all reviews".
        static let pageReviewCount = 4
        /// How many coaches the session keeps for a page's first frame, room for two list answers and the coaches
        /// of the caller's bookings, and how many coaches the lists of bookings may be fetching ahead at a time.
        static let pageCacheLimit = 120
        static let pagePreloadLimit = 6
        /// The review prompt waits for whatever is presented over the shell to go: how often it looks again, and
        /// how long between two looks.
        static let reviewPromptLooks = 5
        static let reviewPromptWait: Duration = .seconds(1)
        /// The rule of general availability a new coach is offered first: working days, morning to late afternoon.
        static let firstRuleDays = [1, 2, 3, 4, 5]
        static let firstRuleHours = ClockTime(hour: 8)...ClockTime(hour: 17)
        /// The times of day the coach's own week grid can show closed, so a closed half hour can be opened: the first
        /// row to the last, all of them drawn for an empty week and behind a gap's mark otherwise. Hours outside it
        /// show once they are open.
        static let scheduleEditorRows = ClockTime(hour: 6)...ClockTime(hour: 21, minute: 30)
        /// How far around the hours that hold something the coach's grid draws closed rows, in minutes: a stretch
        /// is lengthened by a tap, anything further away is behind the gap's mark.
        static let scheduleEditorMargin = 60

        /// Find's filter: what its sliders offer. The far end of the distance and price sliders and the near end
        /// of the rating slider mean "any".
        enum Filter {
            static let distanceRangeKilometers: ClosedRange<Double> = 1...50
            static let distanceStepKilometers: Double = 1
            /// The rating floors the slider stops on, after "any".
            static let ratingFloors: [Double] = [3.0, 3.5, 4.0, 4.5, 5.0]
            /// The price slider is cut to the prices on the list: the steps it may move in, the smallest that keeps
            /// the stops at or under `maxPriceStops`.
            static let priceSteps: [Decimal] = [1, 5, 10, 25, 50, 100, 250, 500, 1000, 2500, 5000, 10000]
            static let maxPriceStops = 20
        }
    }
}

nonisolated extension AppConfig.FeatureFlags {
    /// Coaches: the tab and every screen behind it.
    static let coaches = true
}

nonisolated extension AppConfig.LaunchArguments {
    /// With the mock data, the mock caller is a coach (a tennis coach with requests waiting), so the Coaching segment
    /// and the coach's side can be walked without a backend; without it the caller is no coach.
    static let mockCoach = "-mock-coach"
    /// With the mock data, the review prompt is raised over the shell for the mock caller's finished session, as a
    /// real launch raises it; without it a mock run never raises the prompt, so no other walk meets a sheet.
    static let mockReviewPrompt = "-mock-review-prompt"
}

nonisolated extension AppConfig.Lists {
    /// The caller's own coach, kept for the first frame so the Coaching segment does not arrive a moment late.
    static let myCoachSnapshot = "coach-mine"
    /// Find's coaches, kept for the first frame of the tab.
    static let coachesSnapshot = "coaches-find"
    /// The finished sessions the review prompt already asked this caller about on this device.
    static let askedReviewsSnapshot = "coach-reviews-asked"
}

nonisolated extension AppConfig.Storage.Keys {
    /// Find's filter as last set (`PersistedCoachFilter` as JSON), restored on launch.
    static let coachFilter = "lily.coaches.filter"
}

nonisolated extension AppConfig.API.Paths {
    static let coaches = "/api/coaches"
    /// `GET` and `PUT`: the caller's own coach; `GET` answers `404 COACH_NOT_FOUND` for someone who is no coach.
    static let myCoach = "\(me)/coach"
    /// `GET`: the effective hours of each date and the coach's pending and approved bookings in the range.
    static let myCoachSchedule = "\(myCoach)/schedule"
    /// `GET ?role=booker|coach`: the caller's bookings on one side.
    static let myBookings = "\(me)/bookings"
    private static let bookings = "/api/bookings"

    /// `POST` adds an uploaded photo to the caller's coach, `PUT` sets the order of the photos it holds.
    static let myCoachPhotos = "\(myCoach)/photos"
    /// `POST` asks for a presigned upload ticket for a coach photo; needs no coach yet.
    static let myCoachPhotoUploads = "\(myCoachPhotos)/uploads"

    /// `DELETE` removes one of the caller's coach's photos.
    static func myCoachPhoto(id: String) -> String {
        "\(myCoachPhotos)/\(id)"
    }

    static func coach(id: String) -> String {
        "\(coaches)/\(id)"
    }

    static func coachSlots(id: String) -> String {
        "\(coach(id: id))/slots"
    }

    static func coachReviews(id: String) -> String {
        "\(coach(id: id))/reviews"
    }

    /// `POST`: asks the coach for a session.
    static func coachBookings(id: String) -> String {
        "\(coach(id: id))/bookings"
    }

    /// `PUT` sets one date's hours, `DELETE` returns it to the general hours; `date` is `yyyy-MM-dd` in the coach's zone.
    static func myCoachOverride(date: String) -> String {
        "\(myCoach)/overrides/\(date)"
    }

    static func booking(id: String) -> String {
        "\(bookings)/\(id)"
    }

    static func bookingApprove(id: String) -> String {
        "\(booking(id: id))/approve"
    }

    static func bookingDecline(id: String) -> String {
        "\(booking(id: id))/decline"
    }

    static func bookingCancel(id: String) -> String {
        "\(booking(id: id))/cancel"
    }

    static func bookingReview(id: String) -> String {
        "\(booking(id: id))/review"
    }
}

nonisolated extension AppConfig.API.Query {
    static let offerID = "offerId"
    static let from = "from"
    static let days = "days"
    static let role = "role"
}
