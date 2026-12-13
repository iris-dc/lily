import Foundation
import Observation

/// The schedule page of one coach: which offer and which week of the device's calendar are on screen, the starts of
/// that pair as a `WeekGrid`, the start the caller chose, and the request for it. Answers are kept per offer and
/// week while the screen lives, so going back to a week costs no request; a change to anything of coaches makes
/// them stale, and the pair on screen is read again while its old grid stays up; the coach is read again with it,
/// since an offer may be what changed. The choice is always a free start of the grid on screen: another offer or
/// week lets it go, and so does an answer that no longer offers it, or an offer whose length or price the coach
/// changed, either of which also closes the request sheet. A read refused because the offer or the coach is gone
/// (the page was opened on a copy of the coach that is no longer true) reads the coach again: the page shows what
/// they offer now, or closes when they are gone or take no bookings. A request that went through keeps its sheet,
/// which then says so (`sent`), and nothing read later closes that sheet or the page under it. The week of starts
/// is drawn through `CoachStartsPicking`, as the page where a session's new time is picked draws its own. The
/// caller's packs are read with the starts: a session of an offer they hold a pack of is taken from that pack
/// unless they say otherwise, whenever the packs answer (`+Pack`).
@Observable
final class CoachScheduleViewModel: CoachStartsPicking {
    /// What one load is for: the view's task restarts when any part moves.
    struct LoadKey: Hashable {
        let offerID: String?
        let week: CalendarDay
        let version: Int
    }

    private struct WeekKey: Hashable {
        let offerID: String
        let week: CalendarDay
    }

    private struct Answer {
        let grid: WeekGrid
        /// The coach-changes version the answer was asked at.
        let version: Int
    }

    private(set) var coach: Coach
    /// The calendar the grid is drawn in: the device's week and zone.
    let calendar: Calendar
    private(set) var offer: CoachOffer?
    private(set) var week: WeekSpan
    private(set) var selectedStart: Date?
    /// The request the sheet fills, `nil` while no sheet is up; SwiftUI clears it when the sheet is swiped away.
    var request: BookingRequest? {
        didSet {
            if let oldValue, request == nil { requestSheetClosed(holding: oldValue) }
        }
    }
    var isRequesting = false
    /// What the sheet shows once its request went through; set once, since the page is left after it.
    var sent: RequestSentModel?
    /// The coach is gone or takes no bookings any more: the page closes, and nothing here is read again.
    private(set) var isClosed = false
    private var answers: [WeekKey: Answer] = [:]
    private var failed: Set<WeekKey> = []
    /// The request of the sheet as it last closed, taken up again when the same session is asked for.
    var lastRequest: BookingRequest?
    /// The coach-changes version the coach on screen was read at; the opener's copy counts as read when it was handed over.
    private var coachVersion: Int
    /// The request went through and the caller is being led on: nothing here is worth another read.
    var hasBooked = false
    /// The request the caller chose to pay for by itself; any other is taken from their pack of the offer.
    var singlyPaidRequestID: String?
    /// The reads of the caller's packs that are out: until they answer, what a request is paid from is open.
    var packReadsOut = 0
    private var hasLoggedOpen = false

    private let repository: any CoachRepository
    let writer: any BookingWriting
    let bookings: any BookingsStore
    /// The caller's packs, which a session may be taken from; `nil` books every session by itself.
    let packs: (any PacksStore)?
    private let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    /// What sends a first message to the coach from a request that was sent; `nil` offers none.
    let messaging: (any SessionMessaging)?
    let logger: any Logging
    let now: () -> Date
    let onBooked: @MainActor (Booking) -> Void

    /// `offerID` is the offer the page opens on (a pack's own, from its card); without one, or with one the
    /// coach no longer has, it opens on the coach's first.
    init(coach: Coach,
         offerID: String? = nil,
         repository: any CoachRepository,
         writer: any BookingWriting,
         bookings: any BookingsStore,
         packs: (any PacksStore)? = nil,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         messaging: (any SessionMessaging)? = nil,
         logger: any Logging,
         calendar: Calendar = .current,
         now: @escaping () -> Date = { .now },
         onBooked: @escaping @MainActor (Booking) -> Void = { _ in }) {
        self.coach = coach
        self.repository = repository
        self.writer = writer
        self.bookings = bookings
        self.packs = packs
        self.changes = changes
        self.errorCenter = errorCenter
        self.messaging = messaging
        self.logger = logger
        self.calendar = calendar
        self.now = now
        self.onBooked = onBooked
        offer = offerID.flatMap { coach.offer(id: $0) } ?? coach.offers.first
        week = WeekSpan(containing: now(), calendar: calendar)
        coachVersion = changes.version
    }

    var loadKey: LoadKey { LoadKey(offerID: offer?.id, week: week.first, version: changes.version) }

    var state: CoachScheduleState {
        guard let key else { return .empty }
        if let answer = answers[key] { return answer.grid.isEmpty ? .empty : .grid(answer.grid) }
        return failed.contains(key) ? .failed : .loading
    }

    /// Never before the week that holds today.
    var canShowPreviousWeek: Bool { week.hasPrevious(at: now(), calendar: calendar) }

    /// Never a week that begins past the booking horizon: nothing in it could be asked for.
    var canShowNextWeek: Bool { week.hasNext(at: now()) }

    /// A tap on a cell: a free start is chosen, the chosen one let go again; nothing else is a choice.
    func select(_ cell: WeekGrid.Cell) {
        guard case .free(let start) = cell else { return }
        selectedStart = selectedStart == start ? nil : start
    }

    /// Another offer has other starts, so the choice goes.
    func chooseOffer(id: String) {
        guard id != offer?.id, let chosen = coach.offer(id: id) else { return }
        offer = chosen
        selectedStart = nil
    }

    func showNextWeek() {
        guard canShowNextWeek else { return }
        show(week.next)
    }

    func showPreviousWeek() {
        guard canShowPreviousWeek else { return }
        show(week.previous)
    }

    /// Reads the starts of the offer and week on screen unless the screen holds an answer that is still good. An
    /// answer made stale by a change stays on screen until the new one lands; a failure with nothing to show
    /// offers a retry. The caller's packs are read beside the coach and the starts, by their store's own rules.
    func load() async {
        logOpenOnce()
        guard !hasBooked, !isClosed else { return }
        async let packsRead: Void = loadPacks()
        if coachVersion != changes.version { await readCoach() }
        await readStarts(recovering: true)
        await packsRead
    }

    /// One read of the starts on screen. A refusal that says the coach on screen is not the coach the backend
    /// holds earns one read of the coach and, when that brought an offer to show, one more read of the starts.
    private func readStarts(recovering: Bool) async {
        guard !isClosed, let offer, let key else { return }
        let version = changes.version
        guard answers[key]?.version != version else { return }
        let span = week
        let query = span.query(in: coach.zone)
        do {
            let slots = try await repository.slots(coachID: coach.id, offerID: offer.id, from: query.from, days: query.days)
            let horizon = now().addingTimeInterval(AppConfig.Coaches.bookingHorizon)
            answers[key] = Answer(grid: WeekGrid(slots: slots.slots, span: span, horizon: horizon), version: version)
            failed.remove(key)
            logger.info(.coaches, "Loaded \(slots.slots.count) starts of coach \(coach.id), offer \(offer.id), "
                + "week of \(span.first.wireText)")
            dropChoiceIfGone()
        } catch {
            guard !AppError.isCancellation(error) else { return }
            if recovering, Self.saysTheCoachMoved(error) {
                logger.warning(.coaches, "Starts of coach \(coach.id), offer \(offer.id) refused (\(error)); "
                    + "reading the coach again")
                if await readCoach() {
                    await readStarts(recovering: false)
                    return
                }
                guard !isClosed else { return }
            }
            logger.error(.coaches, "Loading starts of coach \(coach.id), offer \(offer.id), "
                + "week of \(span.first.wireText) failed: \(error)")
            if answers[key] == nil { failed.insert(key) }
            errorCenter.report(error)
        }
    }

    private static func saysTheCoachMoved(_ error: any Error) -> Bool {
        let refusal = error as? AppError
        return refusal == .offerNotFound || refusal == .coachNotFound
    }

    /// Pull-to-refresh and Try again: every kept answer is stale, and the pair on screen is read again.
    func reload() async {
        answers = answers.mapValues { Answer(grid: $0.grid, version: Self.staleVersion) }
        if let key { failed.remove(key) }
        await load()
    }

    private static let staleVersion = -1

    private var key: WeekKey? {
        offer.map { WeekKey(offerID: $0.id, week: week.first) }
    }

    private func show(_ span: WeekSpan) {
        week = span
        selectedStart = nil
    }
}

/// The coach read again, and what a fresh answer does to the choice and its request.
extension CoachScheduleViewModel {
    /// Reads the coach again: a change to anything of coaches may be an offer the coach edited or removed (a
    /// refused request says so), and a refused read of the starts says the copy on screen is not true. Answers
    /// whether the page now shows the coach as the backend holds them. A coach who is gone closes the page and
    /// says so; one who paused closes it too, for the page behind to say why. Any other failure is left to the
    /// starts' read, which reports its own: one popup.
    @discardableResult
    private func readCoach() async -> Bool {
        let version = changes.version
        do {
            let fresh = try await repository.coach(id: coach.id)
            coachVersion = version
            adopt(fresh)
            guard fresh.listed else {
                logger.warning(.coaches, "Coach \(coach.id) takes no bookings any more; the schedule closes")
                close()
                return false
            }
            return true
        } catch AppError.coachNotFound {
            logger.warning(.coaches, "Coach \(coach.id) is gone; the schedule closes")
            close()
            errorCenter.report(AppError.coachNotFound)
            return false
        } catch {
            if !AppError.isCancellation(error) {
                logger.warning(.coaches, "Reading coach \(coach.id) again for the schedule failed: \(error)")
            }
            return false
        }
    }

    /// Nothing can be asked of this coach any more: the choice and the request go, and the view pops the page.
    /// A request that went through meanwhile keeps the page its sheet stands on.
    private func close() {
        guard !hasBooked else { return }
        selectedStart = nil
        request = nil
        lastRequest = nil
        isClosed = true
    }

    /// The coach as just read. The chosen offer follows its id; when its length or price is no longer what the
    /// screen showed, or it is gone, the choice and the request for it go and its starts are asked for anew.
    private func adopt(_ fresh: Coach) {
        coach = fresh
        let shown = offer
        offer = shown.flatMap { fresh.offer(id: $0.id) } ?? fresh.offers.first
        guard !hasBooked, let shown, offer?.hasSameTerms(as: shown) != true else { return }
        answers = answers.filter { $0.key.offerID != shown.id }
        selectedStart = nil
        request = nil
        lastRequest = nil
        logger.info(.coaches, "Offer \(shown.id) of coach \(fresh.id) changed; the choice is dropped")
    }

    /// A choice the newest answer no longer offers is dropped, and the request for it closes with it. The start
    /// of a request that went through is taken by that request: its sheet stays.
    private func dropChoiceIfGone() {
        guard !hasBooked, let selectedStart, let key, let answer = answers[key], !answer.grid.isFree(selectedStart) else {
            return
        }
        self.selectedStart = nil
        request = nil
        logger.info(.coaches, "The chosen start of coach \(coach.id) is no longer free; the choice is dropped")
    }

    /// One line per screen instance, however often the view's task restarts.
    private func logOpenOnce() {
        guard !hasLoggedOpen else { return }
        hasLoggedOpen = true
        logger.info(.coaches, "Schedule of coach \(coach.id) opened")
    }
}
