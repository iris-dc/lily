import Foundation

/// A coach's page, pushed by value: the id, and the opener's copy of the coach for the first frame.
nonisolated struct CoachDestination: Hashable, Sendable {
    let id: String
    /// The coach as the list that opened the page holds it; `nil` when only the id is known.
    let preview: Coach?

    init(id: String, preview: Coach? = nil) {
        self.id = id
        self.preview = preview
    }

    init(coach: Coach) {
        self.init(id: coach.id, preview: coach)
    }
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
}

/// The coach's own pages behind the Coaching pane's link rows.
nonisolated enum CoachingDestination: Hashable, Sendable {
    /// General availability and the week grid of the coach's own hours.
    case schedule
    case offers
    /// What people read about the coach, and whether they are listed.
    case profile
}

/// An offer's editor, pushed from the Offers page: the offer with this id, or a new one.
nonisolated struct CoachOfferRoute: Hashable, Sendable {
    let offerID: String?
}

/// A rule's editor, pushed from the schedule page: the rule at this index, or a new one.
nonisolated struct CoachRuleRoute: Hashable, Sendable {
    let index: Int?
}
