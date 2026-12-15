import Foundation

/// Body of `PUT /api/me/coach`: creates or replaces the caller's coach, which keeps its rating and counts. The
/// spot is always sent: it is the area the coach is found by. A blank `about`, a blank venue (`locationName`)
/// and a blank `meetingPoint` are omitted, never sent as `null` or empty; a save without a venue leaves the
/// coach with none, and with no meeting point either, which goes only with a venue. Each offer carries the
/// packs it lists and no key for them when it lists none, so an offer saved without packs loses the ones it had.
nonisolated struct SaveCoachPayload: Encodable, Equatable, Sendable {
    let headline: String
    let about: String?
    let types: [EventType]
    let locationName: String?
    let latitude: Double
    let longitude: Double
    let meetingPoint: String?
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
        locationName = draft.trimmedVenueName
        latitude = coordinate.latitude
        longitude = coordinate.longitude
        meetingPoint = draft.trimmedMeetingPoint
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
/// offer as the person saw it (no `price` for a free offer): the backend refuses an offer changed since. `packId`
/// names the caller's pack the session is taken from, and is omitted for a session paid for by itself.
nonisolated struct BookingRequestPayload: Encodable, Equatable, Sendable {
    let clientBookingId: String
    let offerId: String
    let startsAt: Date
    let note: String?
    let minutes: Int
    let price: Price?
    let packId: String?

    init(request: BookingRequest) {
        clientBookingId = request.clientBookingId
        offerId = request.offerID
        startsAt = request.startsAt
        note = request.trimmedNote
        minutes = request.minutes
        price = request.price
        packId = request.packID
    }
}

/// Body of `POST /api/coaches/{coachId}/packs`. `clientPackId` becomes the pack's id, so a repeat after a lost
/// answer finds the request the backend already stored. `sessions` and `price` are the pack as the person saw it
/// on the offer, and `minutes` the length of a session as they saw it: the backend refuses a pack the offer no
/// longer lists, and one of sessions of another length.
nonisolated struct PackRequestPayload: Encodable, Equatable, Sendable {
    let clientPackId: String
    let offerId: String
    let sessions: Int
    let price: Price
    let minutes: Int

    init(request: PackRequest) {
        clientPackId = request.clientPackId
        offerId = request.offer.id
        sessions = request.pack.sessions
        price = request.pack.price
        minutes = request.offer.minutes
    }
}

/// Body of `POST /api/bookings/{id}/proposal`: the start one side proposes instead of the one the session has. Who
/// proposes is the caller, and the session keeps its length, so the start is all there is to say.
nonisolated struct ProposeTimePayload: Encodable, Equatable, Sendable {
    let startsAt: Date
}

/// Body of `POST /api/bookings/{id}/proposal/accept` and `.../decline` when the answer names the proposal the
/// caller saw, so the backend answers that one and no newer one. An answer that names none has no body at all,
/// so there is no payload without an id.
nonisolated struct ProposalAnswerPayload: Encodable, Equatable, Sendable {
    let proposalId: String

    init?(proposalID: String?) {
        guard let proposalID else { return nil }
        proposalId = proposalID
    }
}

/// Body of `PUT /api/bookings/{id}/notes`: what was worked on, both parts trimmed, and the homework omitted, never
/// sent as `null`, when there is none.
nonisolated struct SessionNotesPayload: Encodable, Equatable, Sendable {
    let summary: String
    let homework: String?

    init(draft: SessionNotesDraft) {
        summary = draft.trimmedSummary
        homework = draft.trimmedHomework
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
