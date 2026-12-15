import Foundation
import Observation

/// A session's own page, for the person who booked and for the coach. It draws at once the booking its opener or
/// the caller's bookings hold and reads `GET /api/bookings/{id}` behind that: on its first appearance and again
/// whenever anything of coaches changed, never on a timer and never twice for one version of those changes. The
/// first read is judged against the copy the page opened on: a booking that moved since, or is gone, is news to
/// the lists behind the page, which are told. A read that fails is reported, and with nothing to draw the page
/// offers a retry. Cancelling, approving and declining go through the booking writer, whose answer takes the
/// booking's place at once; a refusal was reported by the writer and the booking is read again quietly, so the
/// page shows it as it stands. An approval is asked for on the invitation's sheet wherever the person who booked
/// can be written to. The writes that ask first, and the cancel, are in `SessionPageViewModel+Confirmations.swift`;
/// a new time for the session (the way to the page of free starts, and the answers to a proposal that stands) is
/// in `SessionPageViewModel+NewTime.swift`; both write the same way. A page pushed over this one hands back the
/// booking as its own write left it (`take`). What the page offers is judged at the moment its view hands in,
/// the minute it is drawn at, so the controls leave when the start passes; a tap is judged by the page's own
/// clock.
@Observable
final class SessionPageViewModel {
    let destination: SessionDestination
    /// The booking on screen; `nil` while nothing is known of it.
    private(set) var booking: Booking?
    /// The other side took the caller's proposed time before its withdrawal landed, and the booking on screen is
    /// the session where that moved it: the page says so in a line until the booking changes again.
    var tookNewTimeFirst = false
    /// The write that waits for the caller's word.
    var confirmation: SessionConfirmation?
    /// The booking as it stood when the cancel's question was raised: the caller's word is for that one.
    var cancelAsked: Booking?
    /// The request whose approval waits on the invitation's sheet.
    var inviting: Booking?
    /// A write is out. The buttons stay as they are; a second tap is dropped.
    private(set) var isWriting = false
    /// The backend no longer has the booking for the caller.
    private var isGone = false
    /// The last read failed with nothing to draw.
    private var readFailed = false
    /// The coach-changes version the booking on screen is good for.
    private var readAt: Int?
    /// The version a read that is out was sent at: the view's task starts no second one beside it.
    private var readingAt: Int?
    /// How many reads are out: a retry starts none beside one.
    private var readsOut = 0
    /// Counts the writes that landed: a read sent before one answers an older booking and is dropped.
    private var writesLanded = 0
    private var hasLoggedOpen = false

    private let repository: any BookingRepository
    let writer: any BookingWriting
    private let messaging: any SessionMessaging
    private let identity: any IdentityProvider
    private let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    let logger: any Logging
    let now: () -> Date
    /// Where the conversation with the other side goes: a page on the tab's path, so the path says what covers
    /// this one.
    private let onConversation: (SportGroup) -> Void
    /// Where the page of free starts for a new time goes: on the tab's path too.
    let onNewTime: (NewTimeDestination) -> Void

    init(destination: SessionDestination,
         starting: Booking?,
         repository: any BookingRepository,
         writer: any BookingWriting,
         messaging: any SessionMessaging,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now },
         onConversation: @escaping (SportGroup) -> Void = { _ in },
         onNewTime: @escaping (NewTimeDestination) -> Void = { _ in }) {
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

    private var bookingID: String { destination.bookingID }

    /// How far the page has come, as its fades are keyed: a booking read again in place is no new arrival.
    var phase: LoadPhase {
        if isGone { return .gone }
        if booking != nil { return .arrived }
        return readFailed ? .failed : .waiting
    }

    /// The side the caller is on: what the booking says once it is known, else what the opener said.
    var role: BookingRole { booking?.role(of: identity.currentUserID) ?? destination.role }

    /// The grid's actions at `moment`, the conversation among them only where one can be offered and a new
    /// time only for a side that may propose one.
    func actions(at moment: Date) -> [SessionAction] {
        guard let booking else { return [] }
        return booking.sessionActions(as: role, now: moment, offersChat: messaging.offersChat(for: booking, as: role))
    }

    /// "Where it stands" at `moment`.
    func steps(at moment: Date) -> [SessionStep] {
        booking.map { SessionTimeline.steps(for: $0, role: role, now: moment) } ?? []
    }

    /// Whether the page offers the coach's two answers at `moment`.
    func offersAnswer(at moment: Date) -> Bool { booking?.isAnswerable(by: role, now: moment) ?? false }

    /// What the page's foot calls off at `moment`, if anything.
    func cancel(at moment: Date) -> SessionCancel? { booking?.sessionCancel(for: role, now: moment) }

    /// The same four by the page's own clock: what a tap is judged by, whatever the screen drew a moment ago.
    var actions: [SessionAction] { actions(at: now()) }
    var steps: [SessionStep] { steps(at: now()) }
    var offersAnswer: Bool { offersAnswer(at: now()) }
    var cancel: SessionCancel? { cancel(at: now()) }

    /// What the system's calendar editor is filled in with.
    var calendarDraft: CalendarDraft? { booking?.calendarDraft(for: role) }

    /// The view's task: the first appearance, and every change to anything of coaches, read the booking unless
    /// it was read at this version already or a read sent at it is still out. A booking that is gone is not
    /// asked for again.
    func loadIfStale() async {
        logOpenOnce()
        let version = changes.version
        guard !isGone, readAt != version, readingAt != version else { return }
        await read()
    }

    /// "Try again": the retry gives way to the wait, and nothing starts beside a read that is out.
    func retry() async {
        guard readsOut == 0 else { return }
        readFailed = false
        await read()
    }

    /// Opens (or reopens) the conversation with the other side and hands it on to be pushed over the page.
    func message() async {
        guard let booking else { return }
        if let conversation = await messaging.conversation(for: booking, as: role) { onConversation(conversation) }
    }

    /// Approve on the page: the invitation's sheet where the person who booked can be written to, the approval
    /// at once where they cannot.
    func askToApprove() async {
        guard let booking, offersAnswer, !isWriting else { return }
        guard messaging.offersChat(for: booking, as: role) else { return await approve() }
        inviting = booking
    }

    /// The approval without a message.
    func approve() async {
        _ = await approve(message: nil)
    }

    /// The approval the invitation's sheet sends, with the coach's message or without one; answers whether it
    /// landed. The sheet closes once the request is no longer one to answer: approved, or moved meanwhile, which
    /// the popup said, or past its start, where nothing is sent.
    func approve(message: String?) async -> Bool {
        guard !isWriting else { return false }
        var landed = false
        if offersAnswer {
            landed = await write { [writer] in await writer.approve($0, message: message) }
        }
        if isGone || !offersAnswer { inviting = nil }
        return landed
    }

    /// Takes the booking as a write made on a page pushed over this one left it, the way the answer of the
    /// page's own write is taken: at once, and a read sent before it is dropped. `nil` is a booking the backend
    /// no longer has for the caller. The write recorded its change, so the page's own read follows as the
    /// confirmation; whether it answers or fails, what was handed over stands meanwhile.
    func take(_ fresh: Booking?) {
        guard let fresh else { return markGone() }
        put(fresh)
        writesLanded += 1
        logger.debug(.coaches, "Booking \(bookingID) handed back to its page as a write elsewhere left it")
    }

    /// One write through the booking writer; answers whether it landed. Its answer is the booking as the
    /// backend now holds it and takes the page; no second read follows it. Without an answer the writer reported
    /// why, and the booking is read again quietly so the page shows it as it stands.
    @discardableResult
    func write(_ send: (Booking) async -> Booking?) async -> Bool {
        guard let booking, !isWriting else { return false }
        isWriting = true
        defer { isWriting = false }
        let before = changes.version
        if let fresh = await send(booking) {
            put(fresh)
            writesLanded += 1
            // Good for the version the write itself moved the counter to; a change that arrived while it was out
            // is still owed a read.
            if readAt == before, changes.version == before + 1 { readAt = changes.version }
            return true
        }
        logger.debug(.coaches, "Booking \(bookingID) was not changed; the session is read again")
        await read(quietly: true)
        return false
    }

    /// Reads the booking. `quietly` is the read that follows a refused write: the writer reported the refusal
    /// and told the lists of the booking it read back, so this read reports nothing and records no change.
    private func read(quietly: Bool = false) async {
        guard let userID = identity.currentUserID else { return }
        let (version, writes) = (changes.version, writesLanded)
        readsOut += 1
        readingAt = version
        defer {
            readsOut -= 1
            if readingAt == version { readingAt = nil }
        }
        do {
            let fresh = try await repository.booking(id: bookingID)
            guard identity.isStillCaller(userID, orDrop: "Session answer", logger: logger) else { return }
            guard writes == writesLanded else {
                logger.debug(.coaches, "Booking \(bookingID) was read before a write landed; the answer is dropped")
                return
            }
            show(fresh, readAt: version, tellingTheLists: !quietly)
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

    /// Takes the booking a read sent at `version` answered. The page's first read is judged against the copy it
    /// opened on: one that differs is news to the lists behind the page, which a change tells them, and the
    /// page's own task, started again by that change, reads nothing. A later read follows a change somebody
    /// recorded, which told the lists already, and the same booking is no news, so no read leads to another.
    private func show(_ fresh: Booking, readAt version: Int, tellingTheLists: Bool) {
        let isNews = tellingTheLists && readAt == nil && booking != nil && booking != fresh
        put(fresh)
        (readFailed, readAt) = (false, version)
        guard isNews else { return }
        changes.recordChange()
        logger.debug(.cache, "Booking \(bookingID) moved behind its page; sibling screens invalidated")
        // Good for the version this change moved the counter to; one that arrived while the read was out is
        // still owed a read.
        if changes.version == version + 1 { readAt = changes.version }
    }

    /// Puts `fresh` on screen. What the page said of the booking it replaces goes with it.
    private func put(_ fresh: Booking) {
        if fresh != booking { tookNewTimeFirst = false }
        booking = fresh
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
