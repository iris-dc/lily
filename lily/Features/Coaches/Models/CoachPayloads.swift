import Foundation

/// Body of `PUT /api/me/coach`: creates or replaces the caller's coach, which keeps its rating and counts. A blank
/// `about` is omitted, never sent as `null`.
nonisolated struct SaveCoachPayload: Encodable, Equatable, Sendable {
    let headline: String
    let about: String?
    let types: [EventType]
    let locationName: String
    let latitude: Double
    let longitude: Double
    let timeZone: String
    let offers: [CoachOffer]
    let weeklyHours: [WeeklyHours]
    let listed: Bool

    /// `nil` while the draft has no spot on the map; callers validate the draft first.
    init?(draft: CoachDraft) {
        guard let coordinate = draft.coordinate else { return nil }
        headline = draft.trimmedHeadline
        about = draft.about.nonBlankTrimmed
        types = draft.types
        locationName = draft.composedLocationName
        latitude = coordinate.latitude
        longitude = coordinate.longitude
        timeZone = draft.timeZone
        offers = draft.trimmedOffers
        weeklyHours = draft.weeklyHours
        listed = draft.listed
    }
}

/// Body of `PUT /api/me/coach/overrides/{date}`: that date's own hours; none closes the day.
nonisolated struct HoursOverridePayload: Encodable, Equatable, Sendable {
    let hours: [HoursInterval]
}

/// Body of `POST /api/coaches/{coachId}/bookings`. `clientBookingId` becomes the booking's id, so a repeat after a
/// lost answer finds the request the backend already stored; a blank note is omitted. `minutes` and `price` are the
/// offer as the person saw it (no `price` for a free offer): the backend refuses an offer changed since.
nonisolated struct BookingRequestPayload: Encodable, Equatable, Sendable {
    let clientBookingId: String
    let offerId: String
    let startsAt: Date
    let note: String?
    let minutes: Int
    let price: Price?

    init(request: BookingRequest) {
        clientBookingId = request.clientBookingId
        offerId = request.offerID
        startsAt = request.startsAt
        note = request.trimmedNote
        minutes = request.minutes
        price = request.price
    }
}

/// Body of `POST /api/bookings/{id}/review`: the stars, with the tags and the text omitted when there are none.
nonisolated struct ReviewPayload: Encodable, Equatable, Sendable {
    let stars: Int
    let tags: [ReviewTag]?
    let text: String?

    init(draft: ReviewDraft) {
        stars = draft.stars
        tags = draft.tags.isEmpty ? nil : draft.tags
        text = draft.trimmedText
    }
}
