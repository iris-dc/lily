import Foundation
import Observation

/// The review of one finished session: the stars, up to four quick tags, an optional text, and the one write. The
/// sheet starts as the question with five empty stars; the first star makes it the form. Posting goes through
/// `BookingWriting`, which reports a failure itself and brings the session up to date; the sheet is done once the
/// review is posted, or once the session can no longer be reviewed (`REVIEW_NOT_ALLOWED`: the popup says why).
@Observable
final class CoachReviewViewModel {
    let booking: Booking
    private(set) var draft = ReviewDraft()
    private(set) var isPosting = false
    /// The sheet has nothing more to do and closes.
    private(set) var isDone = false

    private let writer: any BookingWriting
    private let bookings: any BookingsStore
    private let format: SessionTimeFormat
    private let logger: any Logging
    private let now: () -> Date

    init(booking: Booking,
         writer: any BookingWriting,
         bookings: any BookingsStore,
         format: SessionTimeFormat = SessionTimeFormat(),
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.booking = booking
        self.writer = writer
        self.bookings = bookings
        self.format = format
        self.logger = logger
        self.now = now
    }

    var title: String { AppBranding.Coaches.Review.title(coach: booking.shownCoachName) }

    /// "Private lesson · Yesterday, 18:00 – 19:00": which session the question is about.
    var sessionLine: String {
        AppBranding.Groups.caption([booking.offer.name,
                                    format.session(from: booking.startsAt, to: booking.endsAt, relativeTo: now())])
    }

    var stars: Int { draft.stars }
    /// A star was chosen: the sheet is the whole form.
    var isWriting: Bool { draft.stars > 0 }
    var isTextTooLong: Bool { draft.isTextTooLong }
    var canPost: Bool { draft.isValid && !isPosting }

    var text: String {
        get { draft.text }
        set { draft.text = newValue }
    }

    /// A tap on a star: that many, as often as the caller likes.
    func rate(_ stars: Int) {
        guard AppConfig.Coaches.starsRange.contains(stars), !isPosting else { return }
        draft.stars = stars
    }

    func isChosen(_ tag: ReviewTag) -> Bool {
        draft.tags.contains(tag)
    }

    /// On when it was off and fewer than four are chosen, off when it was on.
    func toggle(_ tag: ReviewTag) {
        guard !isPosting else { return }
        draft.toggle(tag)
    }

    /// Posts the review. A second tap while it is out is dropped, and a repeat after a lost answer is the
    /// backend's stored review again. A refusal was reported by the writer; the sheet stays for another try unless
    /// the session, read again, can no longer be reviewed. Only a copy that says so closes it: a store that
    /// holds none (its list never answered) says nothing of the session, and what was typed stays.
    func post() async {
        guard canPost else { return }
        isPosting = true
        let posted = await writer.review(booking, draft)
        isPosting = false
        let isClosedToReview = bookings.booking(id: booking.id).map { !$0.canReview } ?? false
        guard posted || isClosedToReview else { return }
        if !posted { logger.info(.coaches, "Booking \(booking.id) can no longer be reviewed; the review sheet closes") }
        isDone = true
    }
}
