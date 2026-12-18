import Foundation
import Observation

/// A session's own page, for the person who booked and for the coach. It draws at once the booking its opener or
/// the caller's bookings hold and reads `GET /api/bookings/{id}` behind that: on its first appearance, again
/// whenever anything of coaches changed, and once each time the app comes back from the background to it, since
/// nothing tells a page what happened to its booking while the app was away (`AppStays`; a scene that was only
/// inactive kept its connection and reads nothing); never on a timer and never twice for one of those
/// occasions. The first read is judged against the copy the page opened on, and a read after a return
/// against the copy from before it: a booking that moved since, or is gone, is news to the lists behind the
/// page, which are told. A read that fails is reported, and with nothing to draw the page offers a retry.
/// Cancelling, approving and declining go through the booking writer, whose answer takes the booking's place at
/// once; a refusal was reported by the writer and the booking is read again quietly, so the page shows it as it
/// stands. Every write is the caller's word on the booking as they saw it (`write(for:about:_:)`), by the rule
/// every such word goes by (`BookingWordGating`): it is sent only on a copy the page read itself, no older
/// than the app's last return, and only while that still stands as the caller saw it. The opener's copy is
/// none: a word on it waits for the page's first read, or repeats it aloud where it failed.
/// An approval is asked for on the invitation's sheet wherever the person who booked can be written to. The
/// writes that ask first, the approval and the cancel are in `SessionPageViewModel+Confirmations.swift`; a new
/// time for the session (the way to the page of free starts, and the answers to a proposal that stands) is in
/// `SessionPageViewModel+NewTime.swift`; what the page offers at a moment, and the conversation, in
/// `SessionPageViewModel+Offers.swift`. A page pushed over this one hands back the booking as its own write
/// left it (`take`).
@Observable
final class SessionPageViewModel {
    /// How a write meant for the booking as the caller saw it ended.
    enum WriteOutcome: Equatable {
        /// The backend took it; its answer is on screen.
        case landed
        /// The writer reported why not, and the booking was read again quietly.
        case refused
        /// Not sent: the booking no longer stands as the caller saw it.
        case moved
        /// Not sent: the page's copy is older than the app's last return and could not be read, which was
        /// reported; or another write is out.
        case unsent
    }

    /// What a read was sent for: a count of the changes to coaches, in one stay of the app.
    private struct Occasion: Hashable {
        let version: Int
        let stay: Int
    }

    let destination: SessionDestination
    /// The booking on screen; `nil` while nothing is known of it.
    private(set) var booking: Booking?
    /// The other side took the caller's proposed time before its withdrawal landed, and the booking on screen is
    /// the session where that moved it: the page says so in a line until the booking changes again.
    var tookNewTimeFirst = false
    /// The write that waits for the caller's word.
    var confirmation: SessionConfirmation?
    /// The booking as it stood when the question on screen was raised: the caller's word is for that one.
    var asked: Booking?
    /// The request whose approval waits on the invitation's sheet.
    var inviting: Booking?
    /// A write is out. The buttons stay as they are; a second tap is dropped.
    private(set) var isWriting = false
    /// The backend no longer has the booking for the caller.
    private(set) var isGone = false
    /// The last read failed with nothing to draw.
    private var readFailed = false
    /// The coach-changes version the booking on screen is good for.
    private var readAt: Int?
    /// The stay of the app the booking on screen was asked for in. One from an earlier stay is older than the
    /// app's last return: it is owed a read, and nothing is written on it. `nil` for the opener's copy, which
    /// the page has not read: the card that handed it over may have read it before that return.
    private var shownInStay: Int?
    /// The reads that are out, by what each was sent for. One asked for on an occasion a read is out for
    /// joins it, the view's task and a write alike; one for another occasion is sent beside it.
    private var readsOut: [Occasion: Task<Void, Never>] = [:]
    /// Counts the writes that landed: a read sent before one answers an older booking and is dropped.
    private var writesLanded = 0
    private var hasLoggedOpen = false

    private let repository: any BookingRepository
    let writer: any BookingWriting
    let messaging: any SessionMessaging
    private let identity: any IdentityProvider
    private let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    let logger: any Logging
    let now: () -> Date
    /// Where the conversation with the other side goes: a page on the tab's path, so the path says what covers
    /// this one.
    let onConversation: (SportGroup) -> Void
    /// Where the page of free starts for a new time goes: on the tab's path too.
    let onNewTime: (NewTimeDestination) -> Void
    /// Whether a conversation that was waited for may still open: for the caller who asked, over this page.
    let places: any PlaceKeeping
    /// The rule every write on the booking goes by, and the stay of the app a read is stamped with.
    let words: any BookingWordGating

    init(destination: SessionDestination,
         starting: Booking?,
         repository: any BookingRepository,
         writer: any BookingWriting,
         messaging: any SessionMessaging,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         words: any BookingWordGating,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now },
         places: (any PlaceKeeping)? = nil,
         onConversation: @escaping (SportGroup) -> Void = { _ in },
         onNewTime: @escaping (NewTimeDestination) -> Void = { _ in }) {
        self.places = places ?? NoPlace(logger: logger)
        self.words = words
        self.onConversation = onConversation
        self.onNewTime = onNewTime
        self.destination = destination
        booking = starting
        self.repository = repository
        self.writer = writer
        self.messaging = messaging
        self.identity = identity
        self.changes = changes
        self.errorCenter = errorCenter
        self.logger = logger
        self.now = now
    }

    var bookingID: String { destination.bookingID }

    /// How far the page has come, as its fades are keyed: a booking read again in place is no new arrival.
    var phase: LoadPhase {
        if isGone { return .gone }
        if booking != nil { return .arrived }
        return readFailed ? .failed : .waiting
    }

    /// The side the caller is on: what the booking says once it is known, else what the opener said.
    var role: BookingRole { booking?.role(of: identity.currentUserID) ?? destination.role }

    /// The stay the app is in.
    private var stay: Int { words.stay }
    /// Whether the booking on screen is from before the app was last in the background.
    private var isOlderThanReturn: Bool { shownInStay != stay }

    /// The view's task while the app is on the page: the first appearance, every change to anything of coaches
    /// and every return of the app from the background read the booking, unless it was read for this occasion
    /// already; a call made while a read for it is out joins that one. A booking that is gone is not asked for
    /// again.
    func loadIfStale() async {
        logOpenOnce()
        guard !isGone, readAt != changes.version || isOlderThanReturn else { return }
        await read()
    }

    /// "Try again": the retry gives way to the wait, and nothing starts beside a read that is out.
    func retry() async {
        guard readsOut.isEmpty else { return }
        readFailed = false
        await read()
    }

    /// Takes the booking as a write made on a page pushed over this one left it, the way the answer of the
    /// page's own write is taken: at once, and a read sent before it is dropped. `nil` is a booking the backend
    /// no longer has for the caller. The write recorded its change, so the page's own read follows as the
    /// confirmation; whether it answers or fails, what was handed over stands meanwhile.
    func take(_ fresh: Booking?) {
        guard let fresh else { return markGone() }
        put(fresh, askedIn: stay)
        writesLanded += 1
        logger.debug(.coaches, "Booking \(bookingID) handed back to its page as a write elsewhere left it")
    }

    /// One write through the booking writer, the caller's word on `asked`: the booking as they saw it at the
    /// tap, or when the question they answered was raised. The page's copy is held against it by the rule every
    /// such word goes by (`BookingWordGating`): one older than the app's last return is read first, aloud, and
    /// nothing is sent when that read fails; nor on a booking that no longer stands as `asked` did, in what
    /// the word is `about`. The writer's answer is the booking as the backend now holds it and takes the page;
    /// no second read follows it. Without an answer the writer reported why, and the booking is read again
    /// quietly so the page shows it as it stands.
    @discardableResult
    func write(for asked: Booking,
               about word: BookingWord = .booking,
               _ send: (Booking) async -> Booking?) async -> WriteOutcome {
        guard !isWriting else { return .unsent }
        isWriting = true
        defer { isWriting = false }
        let standing = await words.standing(of: asked, about: word, in: self)
        guard case .stands(let booking) = standing else {
            if case .moved = standing { return .moved }
            return .unsent
        }
        let (before, sentIn) = (changes.version, stay)
        if let fresh = await send(booking) {
            put(fresh, askedIn: sentIn)
            writesLanded += 1
            // Good for the version the write itself moved the counter to; a change that arrived while it was out
            // is still owed a read.
            if readAt == before, changes.version == before + 1 { readAt = changes.version }
            return .landed
        }
        logger.debug(.coaches, "Booking \(bookingID) was not changed; the session is read again")
        await read(quietly: true)
        return .refused
    }

    /// Reads the booking, once for an occasion: a call made while a read for it is out waits for that one. The
    /// read is the page's own, not its caller's, so a view's task that is restarted takes no request down with
    /// it. `quietly` is the read that follows a refused write: the writer reported the refusal and told the
    /// lists of the booking it read back, so this read reports nothing and records no change.
    private func read(quietly: Bool = false) async {
        let occasion = Occasion(version: changes.version, stay: stay)
        if let out = readsOut[occasion] { return await out.value }
        let sent = Task { [self] in
            await readOnce(for: occasion, quietly: quietly)
            readsOut[occasion] = nil
        }
        readsOut[occasion] = sent
        await sent.value
    }

    private func readOnce(for sent: Occasion, quietly: Bool) async {
        guard let userID = identity.currentUserID else { return }
        let writes = writesLanded
        do {
            let fresh = try await repository.booking(id: bookingID)
            guard identity.isStillCaller(userID, orDrop: "Session answer", logger: logger) else { return }
            guard writes == writesLanded, sent.stay >= shownInStay ?? sent.stay else {
                logger.debug(.coaches, "Booking \(bookingID) was read before what is on screen; the answer is dropped")
                return
            }
            show(fresh, readFor: sent, tellingTheLists: !quietly)
            logger.info(.coaches, "Loaded booking \(bookingID)")
        } catch AppError.bookingNotFound {
            markGone()
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.error(.coaches, "Loading booking \(bookingID) failed: \(error)")
            // What is on screen stays; only a page with nothing to draw offers the retry.
            if booking == nil { readFailed = true }
            if !quietly { errorCenter.report(error) }
        }
    }

    /// Takes the booking a read sent for `occasion` answered. The page's first read is judged against the copy
    /// it opened on, and a read after the app's return against the copy from before it: one that differs is
    /// news to the lists behind the page, which a change tells them, and the page's own task, started again by
    /// that change, reads nothing. Any other read follows a change somebody recorded, which told the lists
    /// already, and the same booking is no news, so no read leads to another.
    private func show(_ fresh: Booking, readFor occasion: Occasion, tellingTheLists: Bool) {
        let isUntold = readAt == nil || shownInStay != occasion.stay
        let isNews = tellingTheLists && isUntold && booking != nil && booking != fresh
        put(fresh, askedIn: occasion.stay)
        (readFailed, readAt) = (false, occasion.version)
        guard isNews else { return }
        changes.recordChange()
        logger.debug(.cache, "Booking \(bookingID) moved behind its page; sibling screens invalidated")
        // Good for the version this change moved the counter to; one that arrived while the read was out is
        // still owed a read.
        if changes.version == occasion.version + 1 { readAt = changes.version }
    }

    /// Puts `fresh`, asked of the backend in `stay`, on screen. What the page said of the booking it replaces
    /// goes with it.
    private func put(_ fresh: Booking, askedIn stay: Int) {
        if fresh != booking { tookNewTimeFirst = false }
        booking = fresh
        shownInStay = stay
    }

    /// The backend no longer has the booking for the caller: the page says so, and the lists that still show it
    /// are told, once.
    private func markGone() {
        guard !isGone else { return }
        isGone = true
        logger.warning(.coaches, "Booking \(bookingID) is gone; its page says so")
        changes.recordChange()
    }

    /// One line per screen instance, however often the view's task restarts.
    private func logOpenOnce() {
        guard !hasLoggedOpen else { return }
        hasLoggedOpen = true
        logger.info(.coaches, "Session \(bookingID) opened as the \(role.wireName), booking known: \(booking != nil)")
    }
}

extension SessionPageViewModel: BookingHolding {
    func copy(of bookingID: String) -> BookingCopy? {
        guard !isGone, bookingID == self.bookingID, let booking else { return nil }
        return BookingCopy(booking: booking, stay: shownInStay)
    }

    func read(_ bookingID: String) async {
        await read()
    }
}
