import Foundation
import Observation

/// The Coaching pane: the coach's bookings (`GET /api/me/bookings?role=coach`) laid out as requests to answer and
/// the sessions agreed, and the three writes on them. It has no store: the list is read when the pane shows and
/// again whenever anything of coaches changed, never polled. An answer or a cancel goes through the booking
/// writer, whose answer takes the booking's place at once; a refusal (the request was withdrawn meanwhile, its
/// start passed) was reported by the writer and the list is read again, so the card shows as the booking stands.
@Observable
final class CoachingDashboardViewModel {
    private(set) var bookings: [Booking] = []
    private(set) var hasLoaded = false
    private(set) var loadFailed = false
    /// The request whose decline waits for the coach's word.
    var declining: Booking?
    /// The confirmed session whose cancel waits for the coach's word.
    var cancelling: Booking?
    /// The bookings a write is out for. Their buttons stay as they are; a second tap is dropped.
    private(set) var busy: Set<String> = []
    /// Whose list is held, and the coach-changes version it was read at.
    private var loadedFor: LoadKey?
    private var isOpeningChat = false

    private struct LoadKey: Equatable {
        let userID: String
        let version: Int
    }

    private let repository: any BookingRepository
    private let identity: any IdentityProvider
    private let writer: any BookingWriting
    private let store: any CoachProfileStore
    private let conversations: any ConversationStarting
    private let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let calendar: Calendar
    private let now: () -> Date
    /// Where the conversation a card's chat circle opened goes: onto the tab's stack.
    private let onConversation: @MainActor (SportGroup) -> Void

    init(repository: any BookingRepository,
         identity: any IdentityProvider,
         writer: any BookingWriting,
         store: any CoachProfileStore,
         conversations: any ConversationStarting,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         calendar: Calendar = .current,
         now: @escaping () -> Date = { .now },
         onConversation: @escaping @MainActor (SportGroup) -> Void = { _ in }) {
        self.repository = repository
        self.identity = identity
        self.writer = writer
        self.store = store
        self.conversations = conversations
        self.changes = changes
        self.errorCenter = errorCenter
        self.logger = logger
        self.calendar = calendar
        self.now = now
        self.onConversation = onConversation
    }

    var state: ListState {
        ListState(isInitialLoad: !hasLoaded && !loadFailed, isEmpty: bookings.isEmpty, loadFailed: loadFailed)
    }
    var agenda: CoachingAgenda { CoachingAgenda(bookings: bookings, now: now(), calendar: calendar) }
    /// The moment the cards are worded against ("Tomorrow", "2 hr. ago").
    var moment: Date { now() }
    var rating: CoachRating { store.coach?.rating ?? .none }
    /// Off the list by the coach's own switch.
    var isPaused: Bool { store.coach.map { !$0.listed } ?? false }

    func canAnswer(_ booking: Booking) -> Bool {
        booking.canAnswer(now: now()) && !busy.contains(booking.id)
    }

    func canCancel(_ booking: Booking) -> Bool {
        booking.canCancel(now: now()) && !busy.contains(booking.id)
    }

    /// Reads the list unless it was read for this caller at this version of the coach changes already. Another
    /// caller's list is dropped first, and a guest has none.
    func loadIfStale() async {
        guard let userID = identity.currentUserID else {
            clear()
            return
        }
        guard loadedFor != LoadKey(userID: userID, version: changes.version) else { return }
        if loadedFor?.userID != userID { clear() }
        await load(reporting: true)
    }

    /// Pull-to-refresh and Try again.
    func reload() async {
        await load(reporting: true)
    }

    func approve(_ booking: Booking) async {
        guard canAnswer(booking) else { return }
        await write(on: booking) { [writer] in await writer.approve(booking) }
    }

    /// A decline cannot be taken back, so it asks first.
    func askToDecline(_ booking: Booking) {
        guard canAnswer(booking) else { return }
        declining = booking
    }

    func decline(_ booking: Booking) async {
        guard canAnswer(booking) else { return }
        await write(on: booking) { [writer] in await writer.decline(booking) }
    }

    /// Cancelling a confirmed session tells the person who booked, so it asks first.
    func askToCancel(_ booking: Booking) {
        guard canCancel(booking) else { return }
        cancelling = booking
    }

    func cancel(_ booking: Booking) async {
        guard canCancel(booking) else { return }
        await write(on: booking) { [writer] in await writer.cancel(booking) }
    }

    /// Whether a card offers the conversation with the person who booked: chat can be pulled from a build.
    var offersChat: Bool { AppConfig.FeatureFlags.chat }

    /// Opens the direct conversation with the person who booked; a second tap while one is opening is dropped.
    func openChat(with booking: Booking) async {
        guard offersChat, !isOpeningChat else { return }
        isOpeningChat = true
        defer { isOpeningChat = false }
        if let conversation = await conversations.start(with: booking.bookerId) { onConversation(conversation) }
    }

    /// One write through the booking writer. Its answer is the booking as the backend now holds it and takes the
    /// card's place; the list needs no second read for it. Without an answer the writer reported why, and the
    /// list is read again quietly so a booking that moved shows as it stands.
    private func write(on booking: Booking, _ send: () async -> Booking?) async {
        busy.insert(booking.id)
        defer { busy.remove(booking.id) }
        let before = changes.version
        if let fresh = await send() {
            if let index = bookings.firstIndex(where: { $0.id == fresh.id }) { bookings[index] = fresh }
            // Good for the version the write itself moved the counter to; a change that arrived while it was out
            // (a request just made) is still owed a read.
            if let held = loadedFor, held.version == before, changes.version == before + 1 {
                loadedFor = LoadKey(userID: held.userID, version: changes.version)
            }
        } else {
            logger.debug(.coaches, "Booking \(booking.id) was not changed; the coach's list is read again")
            await load(reporting: false)
        }
    }

    private func clear() {
        (bookings, hasLoaded, loadFailed, loadedFor) = ([], false, false, nil)
    }

    private func load(reporting: Bool) async {
        guard let userID = identity.currentUserID else { return }
        let key = LoadKey(userID: userID, version: changes.version)
        do {
            let loaded = try await repository.bookings(as: .coach)
            guard identity.isStillCaller(userID, orDrop: "The coach's bookings", logger: logger) else { return }
            (bookings, hasLoaded, loadFailed, loadedFor) = (loaded, true, false, key)
            logger.info(.coaches, "Loaded \(bookings.count) bookings of the caller's coach")
        } catch AppError.coachNotFound {
            // The snapshot said coach and the backend says otherwise: the store settles it, and the pane goes with it.
            (bookings, hasLoaded, loadFailed) = ([], true, false)
            logger.warning(.coaches, "The caller's coach is gone; reading the own coach again")
            await store.reload()
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.error(.coaches, "Loading the coach's bookings failed: \(error)")
            loadFailed = true
            if reporting { errorCenter.report(error) }
        }
    }
}
