import Foundation

/// A coach's page, pushed by value: the id, and what the opener knows of the coach for the first frame.
nonisolated struct CoachDestination: Hashable, Sendable {
    let id: String
    /// The coach as the list that opened the page holds it; `nil` when the opener holds no copy.
    let preview: Coach?
    /// What an opener without a copy knows of the coach; `nil` when it knows the id alone.
    let intro: CoachIntro?

    init(id: String, preview: Coach? = nil, intro: CoachIntro? = nil) {
        self.id = id
        self.preview = preview
        self.intro = intro
    }

    init(coach: Coach) {
        self.init(id: coach.id, preview: coach)
    }

    /// The coach of a booking, which names them and their sports as they were at the request.
    init(booking: Booking) {
        self.init(id: booking.coachId,
                  intro: CoachIntro(displayName: booking.coachName, deleted: booking.coachDeleted, types: booking.types))
    }
}

/// What an opener that holds no copy of a coach knows of them: the lines of the page's header, drawn until the
/// coach is read.
nonisolated struct CoachIntro: Hashable, Sendable {
    /// A snapshot of the coach's display name; the placeholder when `deleted`.
    let displayName: String
    let deleted: Bool?
    let types: [EventType]

    /// The name every surface shows: the localized "Deleted user" once the account behind the coach is gone.
    var shownName: String { Tombstone.displayName(displayName, deleted: deleted) }
}

/// Every review of a coach, pushed from the page's "See all reviews": the page hands over the reviews it already
/// loaded, so the list opens on content and asks only for what comes after them.
nonisolated struct CoachReviewsDestination: Hashable, Sendable {
    let coach: Coach
    let loaded: [CoachReview]
    /// Where the next page starts; `nil` when `loaded` is everything.
    let nextCursor: String?
}

/// The page where a session is picked and asked for.
nonisolated struct CoachScheduleDestination: Hashable, Sendable {
    let coach: Coach
    /// The offer the page opens on (a pack's own, from its card); `nil` opens on the coach's first.
    let offerID: String?

    init(coach: Coach, offerID: String? = nil) {
        self.coach = coach
        self.offerID = offerID
    }
}

/// The coach's own pages behind the Coaching pane's link rows.
nonisolated enum CoachingDestination: Hashable, Sendable {
    /// General availability and the week grid of the coach's own hours.
    case schedule
    case offers
    /// What people read about the coach, and whether they are listed.
    case profile
    /// The coach's photos, behind the profile editor's row.
    case photos
}

/// What the page of a coach's photos pushes to take a new one.
nonisolated enum CoachPhotoStep: Hashable, Sendable {
    case library, camera
}

/// An offer's editor, pushed from the Offers page: the offer with this id, or a new one.
nonisolated struct CoachOfferRoute: Hashable, Sendable {
    let offerID: String?
}

/// A rule's editor, pushed from the schedule page: the rule at this index, or a new one.
nonisolated struct CoachRuleRoute: Hashable, Sendable {
    let index: Int?
}
