import Foundation
import Observation

/// The schedule page of one coach: which offer and which week of the device's calendar are on screen, the starts of
/// that pair as a `WeekGrid`, the start the caller chose, and the request for it. The weeks lie side by side as
/// pages (`weeks`), and the week after the one on screen is read with it, or as soon as it is the next, so it is
/// there before it slides in (`+Starts`); the reads are the page's own, so a move onto a week whose read is out
/// waits for that read and asks for nothing twice. Answers are kept per offer and week while the screen lives
/// (`KeptWeeks`), so going back to a week costs no request; a change to anything of coaches makes them stale, and
/// the pair on screen is read again while its old grid stays up; the coach is read again with it, since an offer
/// may be what changed. The choice is a free start of the offer on screen and stays while its week is off
/// screen: another offer lets it go, and so does an answer that no longer offers it, or an offer whose length or
/// price the coach changed, either of which also closes the request sheet. A read refused because the offer or
/// the coach is gone (the page was opened on a copy of the coach that is no longer true) reads the coach again:
/// the page shows what they offer now, or closes when they are gone or take no bookings. The request's sheet is
/// not the page's: it stands above the tab's stack (`RequestSheetRaising`), raised for a request and taken down
/// with it. A request that went through hands that sheet what it then says (`sent`), and nothing read later
/// closes the sheet; the caller is led on from there, which leaves this page. The week of starts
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
        /// How often the page stood again after a request that led nowhere.
        let returns: Int
    }

    private(set) var coach: Coach
    /// The calendar the grid is drawn in: the device's week and zone.
    let calendar: Calendar
    private(set) var offer: CoachOffer?
    private(set) var week: WeekSpan
    private(set) var selectedStart: Date?
    /// The request the caller fills on its sheet, `nil` while none is asked for. One that is let go unsent is
    /// kept for the next Continue on the same session, and its sheet goes down.
    var request: BookingRequest? {
        didSet {
            guard let oldValue, request == nil else { return }
            if sent == nil { lastRequest = oldValue }
            sheet.takeDown(oldValue)
        }
    }
    var isRequesting = false
    /// What the sheet says once its request went through, handed to the sheet's host. The page is left after
    /// it, or stands again without it (`requestLedNowhere(after:)`).
    var sent: RequestSentModel?
    /// The coach is gone or takes no bookings any more: the page closes, and nothing here is read again.
    private(set) var isClosed = false
    /// The starts read so far, week by week, by the offer they are of.
    var kept: [String: KeptWeeks] = [:]
    /// The request of the sheet as it last closed, taken up again when the same session is asked for.
    var lastRequest: BookingRequest?
    /// The coach-changes version the coach on screen was read at; the opener's copy counts as read when it was handed over.
    private var coachVersion: Int
    /// The request went through and the caller is being led on: nothing here is worth another read, unless
    /// the page is told that it led nowhere.
    var hasBooked = false
    private var returns = 0
    /// The request the caller chose to pay for by itself; any other is taken from their pack of the offer.
    var singlyPaidRequestID: String?
    /// The reads of the caller's packs that are out: until they answer, what a request is paid from is open.
    var packReadsOut = 0
    /// The reads of the starts that are out: the page's own, so a move takes none of them down (`+Starts`).
    let reads = StartsFlight()
    private var hasLoggedOpen = false

    let repository: any CoachRepository
    let writer: any BookingWriting
    let bookings: any BookingsStore
    /// The caller's packs, which a session may be taken from; `nil` books every session by itself.
    let packs: (any PacksStore)?
    let changes: ChangeTracker
    let errorCenter: ErrorCenter
    /// What sends a first message to the coach from a request that was sent; `nil` offers none.
    let messaging: (any SessionMessaging)?
    let logger: any Logging
    let now: () -> Date
    /// Where the request's sheet stands: above this page, which a request that went through leaves under it.
    let sheet: any RequestSheetRaising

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
         sheet: any RequestSheetRaising) {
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
        self.sheet = sheet
        offer = offerID.flatMap { coach.offer(id: $0) } ?? coach.offers.first
        week = WeekSpan(containing: now(), calendar: calendar)
        coachVersion = changes.version
    }

    var loadKey: LoadKey { LoadKey(offerID: offer?.id, week: week.first, version: changes.version, returns: returns) }

    var coachZone: TimeZone { coach.zone }

    /// From the week that holds today to the last that begins within the booking horizon.
    var weeks: [WeekSpan] { week.pageable(at: now(), calendar: calendar) }

    /// A coach without an offer has no start in any week.
    func state(of week: WeekSpan) -> CoachScheduleState {
        guard let offer else { return .empty }
        return kept[offer.id]?.state(of: week) ?? .loading
    }

    /// Never before the week that holds today.
    var canShowPreviousWeek: Bool { week.hasPrevious(at: now(), calendar: calendar) }

    /// Never a week that begins past the booking horizon: nothing in it could be asked for.
    var canShowNextWeek: Bool { week.hasNext(at: now()) }

    /// A tap on a cell: a free start is chosen, the chosen one let go again; nothing else is a choice. The cell
    /// is what a page draws, and a page draws an answer only once the pages stand: a start the newest answer
    /// holds as taken is let go at once.
    func select(_ cell: WeekGrid.Cell) {
        guard case .free(let start) = cell else { return }
        selectedStart = selectedStart == start ? nil : start
        dropChoiceIfGone()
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
    /// offers a retry. Then, quietly and each only where its answer is not good any more, the week that holds
    /// the choice, so a start chosen a page away is judged by what the coach offers now, and the week the pages
    /// lead on to. The caller's packs are read beside the coach and the starts, by their store's own rules.
    func load() async {
        await read(waitingForNextWeek: true)
    }

    /// Pull-to-refresh and Try again: every kept answer is stale, and the pair on screen is read again, and the
    /// choice's week. The week the pages lead on to follows, with nobody held until it answers.
    func reload() async {
        kept = kept.mapValues { $0.renewed() }
        await read(waitingForNextWeek: false)
    }

    /// The page left the screen: what it has out is ended, and a page that comes back reads anew.
    func endReads() {
        reads.end()
    }

    /// The coach where a change may have been theirs, the starts on screen, the week of the choice and the
    /// week the pages lead on to, in that order, the caller's packs beside them.
    private func read(waitingForNextWeek: Bool) async {
        logOpenOnce()
        guard !hasBooked, !isClosed else { return }
        async let packsRead: Void = loadPacks()
        if coachVersion != changes.version { await readCoach() }
        await readShownWeek()
        await readChosenWeek()
        if waitingForNextWeek {
            await readNextWeek()
        } else {
            followWithNextWeek()
        }
        await packsRead
    }

    /// Another of the page's weeks comes on screen; the choice stays where it was made.
    func show(_ span: WeekSpan) {
        guard span != week, weeks.contains(span) else { return }
        week = span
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
    func readCoach() async -> Bool {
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

    /// Nothing can be asked of this coach any more: the choice and the request go, the reads that are out end,
    /// and the view pops the page. A request that went through meanwhile keeps the page its sheet stands on.
    private func close() {
        guard !hasBooked else { return }
        reads.end()
        selectedStart = nil
        request = nil
        lastRequest = nil
        isClosed = true
    }

    /// `asked` went through and the caller was led nowhere: its sheet had yielded to a screen they asked
    /// for, and this page is where they find themselves when they come back. It stands as before a request
    /// and reads again, so the start just asked for shows as taken; one chosen since stays the choice.
    func requestLedNowhere(after asked: BookingRequest) {
        guard hasBooked else { return }
        hasBooked = false
        sent = nil
        if selectedStart == asked.startsAt { selectedStart = nil }
        request = nil
        lastRequest = nil
        returns += 1
        logger.info(.coaches, "The request made of coach \(coach.id) led nowhere; the schedule stands again")
    }

    /// The coach as just read. The chosen offer follows its id; when its length or price is no longer what the
    /// screen showed, or it is gone, the choice and the request for it go and its starts are asked for anew.
    private func adopt(_ fresh: Coach) {
        coach = fresh
        let shown = offer
        offer = shown.flatMap { fresh.offer(id: $0.id) } ?? fresh.offers.first
        guard !hasBooked, let shown, offer?.hasSameTerms(as: shown) != true else { return }
        kept[shown.id] = nil
        selectedStart = nil
        request = nil
        lastRequest = nil
        logger.info(.coaches, "Offer \(shown.id) of coach \(fresh.id) changed; the choice is dropped")
    }

    /// A choice the newest answer for its week no longer offers is dropped, and the request for it closes with
    /// it. The start of a request that went through is taken by that request: its sheet stays.
    func dropChoiceIfGone() {
        guard !hasBooked, let selectedStart, let offer, let chosenWeek,
              let grid = kept[offer.id]?.grid(of: chosenWeek), !grid.isFree(selectedStart) else {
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
