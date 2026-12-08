import Foundation
import Observation

/// The one presentation of the review sheet, mounted on the shell and reached three ways: "Rate" in My sessions and
/// "Write a review" on a coach's page name the session (`open`), and the prompt raises it by itself once the
/// caller's bookings hold a finished session nobody asked them about on this device (`offerWhenFree`). Showing
/// the sheet is the asking, whichever way it went up: the prompt asks once per session, whatever the answer, and
/// never about one the caller opened themselves; what was asked about is kept per user with the signed-in
/// session's snapshots and goes with them. The sessions that were waiting beside the one shown are not asked
/// about one after the other: they wait for the next launch or sign-in, while a session that ends later is a new
/// occasion. The prompt never lands on another presentation: it waits a moment for one to go and gives up until
/// the next occasion.
@Observable
final class ReviewPrompt: SessionObserver {
    /// The finished session the review sheet is up for; the shell presents the sheet while this is set.
    var presented: Booking?
    /// The sessions that could be reviewed when the sheet last went up in this signed-in session: held back, so
    /// nobody is asked twice in a row. Not kept: the next launch and the next caller start with none.
    private var heldBack: Set<String> = []

    private let bookings: any BookingsStore
    private let identity: any IdentityProvider
    private let snapshots: any ListSnapshotStore
    private let probe: any PresentationProbing
    /// False in a mock run that did not ask for the prompt, so no other walk meets a sheet over the shell.
    private let raisesPrompt: Bool
    private let logger: any Logging
    private let sleep: Sleep

    init(bookings: any BookingsStore,
         identity: any IdentityProvider,
         snapshots: any ListSnapshotStore,
         probe: any PresentationProbing,
         raisesPrompt: Bool = true,
         logger: any Logging,
         sleep: @escaping Sleep = systemSleep) {
        self.bookings = bookings
        self.identity = identity
        self.snapshots = snapshots
        self.probe = probe
        self.raisesPrompt = raisesPrompt
        self.logger = logger
        self.sleep = sleep
    }

    /// The caller's first finished session the prompt has not asked about; what moves when the prompt may be due.
    var candidateID: String? { candidate?.id }

    /// "Rate" and "Write a review": the sheet for that session, asked about before or not, and asked about from
    /// here on, so closing it brings no prompt after it.
    func open(_ booking: Booking) {
        guard presented == nil else { return }
        show(booking)
        logger.info(.coaches, "Review of booking \(booking.id) opened")
    }

    /// The prompt. Run by the shell whenever what decides it moved; `shellIsUp` is false under the landing and the
    /// interests page. With a session to ask about, it looks whether anything is presented and waits for it to go,
    /// a few looks at most; a run cancelled meanwhile (the occasion moved again) raises nothing.
    func offerWhenFree(shellIsUp: Bool) async {
        for look in 1...AppConfig.Coaches.reviewPromptLooks {
            guard shellIsUp, let booking = candidate else { return }
            guard probe.isPresenting else {
                raise(booking)
                return
            }
            if look == AppConfig.Coaches.reviewPromptLooks { break }
            guard (try? await sleep(AppConfig.Coaches.reviewPromptWait)) != nil else { return }
        }
        logger.debug(.coaches, "Review prompt held back: something else is presented")
    }

    /// A screen is being shown under or beside the shell's sheets (a notification's page, an invite link's
    /// sheet): the review goes down as the profile sheet does. The session stays asked about.
    func lower() {
        guard let booking = presented else { return }
        presented = nil
        logger.info(.coaches, "Review of booking \(booking.id) lowered for a screen shown under it")
    }

    func sessionDidEnd() {
        presented = nil
        heldBack = []
    }

    private var candidate: Booking? {
        guard raisesPrompt, presented == nil, bookings.hasLoaded, let userID = identity.currentUserID else { return nil }
        // Looked for before the asked list is read from the device: the shell's body asks on every pass, and
        // most callers have no session to review.
        let waiting = bookings.bookings.filter { $0.canReview && !heldBack.contains($0.id) }
        guard !waiting.isEmpty else { return nil }
        let asked = askedIDs(for: userID)
        return waiting.first { !asked.contains($0.id) }
    }

    private func raise(_ booking: Booking) {
        show(booking)
        logger.info(.coaches, "Review prompt raised for booking \(booking.id)")
    }

    /// The sheet goes up for `booking`, and that is the asking, whoever put it up: "Not now", a swipe and a
    /// posted review all leave the session asked about.
    private func show(_ booking: Booking) {
        if let userID = identity.currentUserID {
            // Only what can still be reviewed is worth remembering, so the list never grows past the caller's bookings.
            let reviewable = Set(bookings.bookings.filter(\.canReview).map(\.id))
            heldBack = reviewable
            let asked = askedIDs(for: userID).intersection(reviewable).union([booking.id])
            snapshots.save(asked.sorted(), for: key(for: userID))
        }
        presented = booking
    }

    private func askedIDs(for userID: String) -> Set<String> {
        Set(snapshots.load([String].self, for: key(for: userID)) ?? [])
    }

    private func key(for userID: String) -> ListSnapshotKey {
        ListSnapshotKey(list: AppConfig.Lists.askedReviewsSnapshot, userID: userID)
    }
}
