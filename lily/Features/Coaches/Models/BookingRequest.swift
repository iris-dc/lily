import Foundation

/// One request for a session, as the request sheet fills it. `clientBookingId` is chosen once and stays whatever is
/// edited afterwards: it becomes the booking's id, so a repeat after a lost answer finds the stored request instead
/// of making a second one, and a repeat with other details is refused rather than booked twice. Only a request
/// whose earlier sending the backend holds as ended goes out under another (`askedAnew()`). The offer's length
/// and price travel as the person saw them: the backend refuses a request for an offer the coach has since changed.
nonisolated struct BookingRequest: Hashable, Sendable, Identifiable {
    /// What names the request on its sheet and in the page's memory, whatever id it goes out under: the id
    /// it was first given.
    let id: String
    private(set) var clientBookingId: String
    let coachID: String
    let offerID: String
    /// The offer's length as the sheet showed it.
    let minutes: Int
    /// The offer's price as the sheet showed it; `nil` for a free offer.
    let price: Price?
    var startsAt: Date
    var note: String
    /// The caller's pack the session is taken from; `nil` for a session paid for by itself.
    var packID: String?

    init(coachID: String,
         offer: CoachOffer,
         startsAt: Date,
         note: String = "",
         clientBookingId: String = CoachOffer.newID(),
         packID: String? = nil) {
        id = clientBookingId
        self.clientBookingId = clientBookingId
        self.coachID = coachID
        offerID = offer.id
        minutes = offer.minutes
        price = offer.price
        self.startsAt = startsAt
        self.note = note
        self.packID = packID
    }

    /// The note as it is sent; `nil` when nothing but whitespace was written.
    var trimmedNote: String? { note.nonBlankTrimmed }
    var isNoteTooLong: Bool { trimmedNote.wireLength > AppConfig.Coaches.noteMaxLength }

    /// Whether `offer` is still what the request was made for: the same length and the same price.
    func agrees(with offer: CoachOffer) -> Bool {
        offer.id == offerID && offer.minutes == minutes && offer.price == price
    }

    /// The same request under an id of its own: the backend holds the one it went out under before as a
    /// booking that has ended, which a repeat would only be answered with again.
    func askedAnew() -> BookingRequest {
        var copy = self
        copy.clientBookingId = CoachOffer.newID()
        return copy
    }

    /// Whether `booking` is this request as the backend stored it: how a replay is told from a reused id. A
    /// session that moved to a proposed time since is still the request for `askedStart`, the start it was
    /// first asked for. The pack is part of what was asked: the same session from another pack, or paid for
    /// by itself, is another request.
    func describes(_ booking: Booking, askedFor askedStart: Date? = nil) -> Bool {
        booking.id == clientBookingId && booking.coachId == coachID && agrees(with: booking.offer)
            && (askedStart ?? booking.startsAt) == startsAt && booking.note == trimmedNote && booking.packId == packID
    }
}

/// A review as its sheet fills it: the stars are required, the tags and the text are not.
nonisolated struct ReviewDraft: Hashable, Sendable {
    /// Nothing chosen yet is zero, which is outside the scale.
    var stars = 0
    var tags: [ReviewTag] = []
    var text = ""

    init(stars: Int = 0, tags: [ReviewTag] = [], text: String = "") {
        self.stars = stars
        self.tags = tags
        self.text = text
    }

    var trimmedText: String? { text.nonBlankTrimmed }
    var isTextTooLong: Bool { trimmedText.wireLength > AppConfig.Coaches.reviewTextMaxLength }
    /// What the backend accepts: stars on the scale, at most four tags each named once, a text within its length.
    var isValid: Bool {
        AppConfig.Coaches.starsRange.contains(stars) && tags.count <= AppConfig.Coaches.maxReviewTags
            && Set(tags).count == tags.count && !isTextTooLong
    }

    /// A tap on a tag: on when it was off and there is room, off when it was on.
    mutating func toggle(_ tag: ReviewTag) {
        if let index = tags.firstIndex(of: tag) {
            tags.remove(at: index)
        } else if tags.count < AppConfig.Coaches.maxReviewTags {
            tags.append(tag)
        }
    }

    /// Whether `review` is this draft as the backend stored it: how a review whose answer was lost is recognised.
    func describes(_ review: CoachReview) -> Bool {
        review.stars == stars && review.tags == tags && review.text == trimmedText
    }
}
