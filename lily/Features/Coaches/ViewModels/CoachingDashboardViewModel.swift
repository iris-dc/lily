import Foundation
import Observation

/// The Coaching pane: the coach's bookings (`GET /api/me/bookings?role=coach`) laid out as what is to answer (the
/// requests, and the new times clients proposed) and the sessions agreed, and the three writes on them. A
/// proposed time is answered on the session's own page, never here. It has no store: the list is read when the
/// pane shows and, ahead of that, for the count in the pane's title, then again once it is stale by the lists'
/// rules or anything of coaches changed; one request at a time, never polled. What the pane shows is a function
/// of that list and a moment the view names, on one calendar: the device's, on the coach's own clock. An answer
/// or a cancel goes through the booking writer, whose answer takes the booking's place at once; a refusal (the
/// request was withdrawn meanwhile, its start passed) was reported by the writer and the list is read again, so
/// the card shows as the booking stands. A write made on another screen (a new time answered on the session's
/// page, the notes written there) shows at once too: its answer stands in for the list's older copy until the
/// list is read again (`CoachSideAnswers`). An approval is asked for on the invitation's sheet wherever the
/// person who booked can be written to. Each copy carries the stay of the app it was read in, so the coach's
/// word on one from before the app's last return has that booking read first (`BookingWordGating`); nothing
/// is read on a return. What the pane reads off the list at a moment is in the `+Agenda` file.
@Observable
final class CoachingDashboardViewModel {
    /// Who asked for a read, which says who is told when it fails.
    private enum Asker {
        /// The pane on screen: the popup says why at once.
        case pane
        /// The pane's title, ahead of the pane: nobody is told until the pane is looked at.
        case title
        /// A write that was refused and reported that itself: nobody is told twice.
        case write
    }

    /// The coach's bookings as they were last read, with this pane's own writes in place.
    private var list: [Booking] = []
    /// The count of coach changes `list` was read at: what a write answered after it is newer.
    private var listVersion = 0
    /// The stay of the app each copy was read in.
    private var stamps = BookingStamps()
    /// The request whose approval waits on the invitation's sheet.
    var inviting: Booking?
    /// The request whose decline waits for the coach's word.
    var declining: Booking?
    /// The confirmed session whose cancel waits for the coach's word.
    var cancelling: Booking?
    /// The bookings a word is out for, read or written. Their buttons stay as they are; a second tap is
    /// dropped. Set by the `+Answers` file too.
    var busy: Set<String> = []
    /// When the list was last read, for whom and at which count of the changes to coaches.
    private var freshness = ContentFreshness.standard
    /// Whose list, and whose failed read, is held.
    private var holder: String?
    /// The failure of a read made for the title, which nobody has been told of yet.
    private var untoldFailure: (any Error)?
    private let reads = SingleFlight()

    private let repository: any BookingRepository
    private let identity: any IdentityProvider
    let writer: any BookingWriting
    let store: any CoachProfileStore
    let messaging: any SessionMessaging
    private let changes: ChangeTracker
    /// What the writes of other screens answered for the coach's side; `nil` for a pane that stands alone.
    private let answers: (any CoachSideAnswers)?
    /// The rule every word on a booking goes by, and the stay of the app a read is stamped with.
    let words: any BookingWordGating
    private let reread: BookingReread
    private let errorCenter: ErrorCenter
    let logger: any Logging
    /// The device's calendar: its first weekday is the week's, whatever clock the pane is on.
    let deviceCalendar: Calendar
    let now: () -> Date
    /// Where the conversation a card's chat circle opened goes: onto the tab's stack.
    let onConversation: @MainActor (SportGroup) -> Void
    /// Whether a conversation that was waited for may still open: for the caller who asked, over the pane.
    let places: any PlaceKeeping
    /// Where the page of the session a card was tapped on goes: onto the tab's stack.
    let onSession: @MainActor (SessionDestination) -> Void

    /// `calendar` is the device's; the pane reads it on the coach's clock.
    init(repository: any BookingRepository,
         identity: any IdentityProvider,
         writer: any BookingWriting,
         store: any CoachProfileStore,
         messaging: any SessionMessaging,
         changes: ChangeTracker,
         answers: (any CoachSideAnswers)? = nil,
         words: any BookingWordGating,
         errorCenter: ErrorCenter,
         logger: any Logging,
         calendar: Calendar = .current,
         now: @escaping () -> Date = { .now },
         places: (any PlaceKeeping)? = nil,
         onConversation: @escaping @MainActor (SportGroup) -> Void = { _ in },
         onSession: @escaping @MainActor (SessionDestination) -> Void = { _ in }) {
        self.repository = repository
        self.identity = identity
        self.writer = writer
        self.store = store
        self.messaging = messaging
        self.changes = changes
        (self.answers, self.words) = (answers, words)
        reread = BookingReread(repository: repository, identity: identity, errorCenter: errorCenter, logger: logger)
        self.errorCenter = errorCenter
        self.logger = logger
        deviceCalendar = calendar
        self.now = now
        self.places = places ?? NoPlace(logger: logger)
        self.onConversation = onConversation
        self.onSession = onSession
    }

    /// The coach's bookings, by start: the list, with a booking a write answered since the list was read in
    /// place of the list's own copy of it. Such an answer may carry another start (a new time that was taken),
    /// so the backend's order, by start and then by id, is restored.
    var bookings: [Booking] {
        guard let answers else { return list }
        let shown = list.map { answers.answer(to: $0.id, after: listVersion) ?? $0 }
        return shown == list ? list : shown.sorted { ($0.startsAt, $0.id) < ($1.startsAt, $1.id) }
    }

    var hasLoaded: Bool { freshness.hasLoaded }
    /// True from a failed read until the next one that answers.
    var loadFailed: Bool { freshness.loadFailed }
    /// The last read of the caller's list answered.
    private var standsRead: Bool { hasLoaded && !loadFailed }
    var state: ListState {
        ListState(isInitialLoad: !hasLoaded && !loadFailed, isEmpty: bookings.isEmpty, loadFailed: loadFailed)
    }
    /// The pane showing, the app coming back to it, or anything of coaches changing under it: reads the list
    /// unless the one held is the caller's and fresh by the lists' rules, and joins a read that is out. A failure
    /// is reported, the one of a read made for the title included, since nobody was told of that. Another
    /// caller's list is dropped first, and a guest has none. Answers whether the list stands read: not after a
    /// failed read, told here or within its cooldown, which is what lets the reads beside this one keep quiet.
    @discardableResult
    func loadIfStale() async -> Bool {
        await readIfStale(for: .pane)
        tellUntoldFailure()
        return standsRead
    }

    /// The same read ahead of the pane, for the count in its title: a failure is logged, and told only once the
    /// pane is looked at.
    func preload() async {
        await readIfStale(for: .title)
    }

    /// Pull-to-refresh and Try again: always reads, unless a read is out, which it joins. Answers as
    /// `loadIfStale` does.
    @discardableResult
    func reload() async -> Bool {
        guard let userID = enter() else { return false }
        await read(for: userID, .pane)
        tellUntoldFailure()
        return standsRead
    }

    /// One write through the booking writer; answers whether it landed. Its answer is the booking as the
    /// backend now holds it and takes the card's place; the list needs no second read for it. Without an answer
    /// the writer reported why, and the list is read again quietly so a booking that moved shows as it stands.
    @discardableResult
    func write(on booking: Booking, _ send: () async -> Booking?) async -> Bool {
        busy.insert(booking.id)
        defer { busy.remove(booking.id) }
        let before = changes.version
        if let fresh = await send() {
            place(fresh, readIn: words.stay)
            // Good for the version the write itself moved the counter to; a change that arrived while it was out
            // (a request just made) is still owed a read.
            if changes.version == before + 1 { freshness.acknowledge(version: changes.version, after: before) }
            return true
        }
        logger.debug(.coaches, "Booking \(booking.id) was not changed; the coach's list is read again")
        if let userID = enter() { await read(for: userID, .write) }
        return false
    }

    /// The caller the pane is read for, once whatever was held for anyone else is dropped; `nil` for a guest.
    private func enter() -> String? {
        guard let userID = identity.currentUserID else {
            clear()
            return nil
        }
        if holder != userID {
            clear()
            holder = userID
        }
        return userID
    }

    /// Puts `fresh`, asked of the backend in `stay`, in place of the list's copy of it.
    private func place(_ fresh: Booking, readIn stay: Int) {
        if let index = list.firstIndex(where: { $0.id == fresh.id }) { list[index] = fresh }
        stamps.bookingRead(fresh.id, in: stay)
    }

    private func clear() {
        (list, listVersion, stamps) = ([], 0, BookingStamps())
        freshness.reset()
        (holder, untoldFailure) = (nil, nil)
    }

    private func readIfStale(for asker: Asker) async {
        guard let userID = enter() else { return }
        switch freshness.decision(now: now(), version: changes.version, userID: userID) {
        case .waitAfterFailure:
            logger.debug(.cache, "Not retrying the coach's bookings yet: a load failed recently")
        case .fresh:
            logger.debug(.cache, "Reusing the coach's bookings: fresh")
        case .stale(let reason):
            logger.debug(.cache, "Reloading the coach's bookings: \(reason)")
            await read(for: userID, asker)
        }
    }

    /// One read at a time: a call made while one is out for the caller joins it, so a pane shown mid-read sends
    /// no second request. What changed while a request was out may be missing from its answer, which is kept all
    /// the same and earns one more request in the same run.
    private func read(for userID: String, _ asker: Asker) async {
        await reads.run(key: userID) { [self] in
            guard await readOnce(for: userID, asker) else { return }
            logger.debug(.cache, "Coaches changed while the coach's bookings were out; reading once more")
            _ = await readOnce(for: userID, asker)
        }
    }

    /// One request, kept for the caller it was made for. Answers whether anything of coaches changed while it
    /// was out; `false` after a dropped answer, a cancellation or a failure.
    private func readOnce(for userID: String, _ asker: Asker) async -> Bool {
        let (version, stay) = (changes.version, words.stay)
        do {
            let loaded = try await repository.bookings(as: .coach)
            guard isStill(userID) else { return false }
            keep(loaded, readAt: version, for: userID)
            stamps.listRead(in: stay)
            logger.info(.coaches, "Loaded \(loaded.count) bookings of the caller's coach")
            return changes.version != version
        } catch AppError.coachNotFound {
            guard isStill(userID) else { return false }
            // The snapshot said coach and the backend says otherwise: the store settles it, and the pane goes with it.
            keep([], readAt: version, for: userID)
            logger.warning(.coaches, "The caller's coach is gone; reading the own coach again")
            await store.reload()
        } catch {
            guard !AppError.isCancellation(error), isStill(userID) else { return false }
            freshness.recordFailure(at: now(), version: version, userID: userID)
            logger.error(.coaches, "Loading the coach's bookings failed: \(error)")
            tell(error, to: asker)
        }
        return false
    }

    private func isStill(_ userID: String) -> Bool {
        identity.isStillCaller(userID, orDrop: "The coach's bookings", logger: logger)
    }

    private func keep(_ loaded: [Booking], readAt version: Int, for userID: String) {
        (list, listVersion) = (loaded, version)
        freshness.recordSuccess(at: now(), version: version, userID: userID)
        untoldFailure = nil
    }

    private func tell(_ failure: any Error, to asker: Asker) {
        switch asker {
        case .pane:
            untoldFailure = nil
            errorCenter.report(failure)
        case .title:
            untoldFailure = failure
        case .write:
            break
        }
    }

    private func tellUntoldFailure() {
        guard let failure = untoldFailure else { return }
        untoldFailure = nil
        errorCenter.report(failure)
    }
}

extension CoachingDashboardViewModel: BookingHolding {
    func copy(of bookingID: String) -> BookingCopy? {
        bookings.first { $0.id == bookingID }.map { BookingCopy(booking: $0, stay: stamps.stay(of: bookingID)) }
    }

    /// One booking read again for the coach's word on it. An answer that differs from the copy shown takes its
    /// place as a write's does and is told to the sibling screens, and to this pane, whose list is thereby
    /// known to be old and is read again on that change; the same one only becomes a copy of this stay. One
    /// the backend no longer has stays as old as it was, so nothing is written on it, until that read drops it.
    func read(_ bookingID: String) async {
        let stay = words.stay
        let answer = await reread.read(bookingID)
        guard answer != .unanswered else { return }
        if case .fresh(let fresh) = answer, fresh == copy(of: bookingID)?.booking {
            return stamps.bookingRead(bookingID, in: stay)
        }
        changes.recordChange()
        logger.debug(.cache, "Booking \(bookingID) moved behind the Coaching pane; sibling screens invalidated")
        guard case .fresh(let fresh) = answer else { return }
        answers?.keep(fresh, at: changes.version)
        place(fresh, readIn: stay)
    }
}
