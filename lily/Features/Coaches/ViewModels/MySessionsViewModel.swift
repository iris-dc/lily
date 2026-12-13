import Foundation
import Observation

/// My sessions: the caller's bookings from the bookings store, laid out as an agenda, the cancel of one, and
/// where its cards lead. The store is the truth and reloads on its own rules; a cancel goes through the booking
/// writer, which puts the answer back into the store, so the row moves to the past ones without a reload. A
/// request is withdrawn at a tap; a confirmed session asks first. A card opens the session's own page and the
/// conversation with its coach, both on the tab's stack; a conversation that answers after the caller left
/// opens nothing. The cards' coaches are fetched ahead, so a coach's page, reached from a card's session, opens
/// whole.
@Observable
final class MySessionsViewModel {
    /// What the cards' ways out run on: who opens the conversation with a coach, whose it is, and the stack the
    /// pages go on.
    struct Routes {
        let messaging: any SessionMessaging
        let identity: any IdentityProvider
        let navigation: AppNavigation
    }

    /// The confirmed session whose cancel waits for the caller's word.
    var confirmation: Booking?
    /// The bookings a cancel is out for. Their buttons stay as they are; a second tap is dropped.
    private(set) var cancelling: Set<String> = []

    private let store: any BookingsStore
    private let writer: any BookingWriting
    private let logger: any Logging
    private let preloader: any CoachPreloading
    private let now: () -> Date
    /// `nil` for a list that leads nowhere: its cards offer no conversation and open nothing.
    private let routes: Routes?

    init(store: any BookingsStore,
         writer: any BookingWriting,
         logger: any Logging,
         preloader: any CoachPreloading = NoOpCoachPreloader(),
         now: @escaping () -> Date = { .now },
         routes: Routes? = nil) {
        self.store = store
        self.writer = writer
        self.logger = logger
        self.preloader = preloader
        self.now = now
        self.routes = routes
    }

    var state: ListState { store.listState }
    var agenda: SessionsAgenda { SessionsAgenda(bookings: store.bookings, now: now()) }
    /// The moment the rows are worded against ("Tomorrow", a finished session's standing).
    var moment: Date { now() }

    func canCancel(_ booking: Booking) -> Bool {
        booking.canCancel(now: now()) && !cancelling.contains(booking.id)
    }

    /// The row's cancel: a request the coach has not answered is withdrawn at once, a confirmed session only after
    /// the confirmation.
    func askToCancel(_ booking: Booking) async {
        guard canCancel(booking) else { return }
        if booking.status == .approved {
            confirmation = booking
        } else {
            await cancel(booking)
        }
    }

    /// Cancels through the writer, which reports a failure and keeps the store right either way.
    func cancel(_ booking: Booking) async {
        guard canCancel(booking) else { return }
        cancelling.insert(booking.id)
        defer { cancelling.remove(booking.id) }
        if await writer.cancel(booking) == nil {
            logger.debug(.coaches, "Booking \(booking.id) was not cancelled; the row stays as the store has it")
        }
    }

    func reload() async {
        await store.reload()
    }

    /// The session's own page, on the tab's path: the pane is the stack's root.
    func open(_ booking: Booking) {
        routes?.navigation.pushOnCoaches(SessionDestination(booking: booking, role: .booker))
    }

    /// Whether a card offers the conversation with its coach: not in a build without chat, nor with a coach whose
    /// account is gone.
    func offersMessage(for booking: Booking) -> Bool {
        routes?.messaging.offersChat(for: booking, as: .booker) ?? false
    }

    /// Opens the conversation with the session's coach on the tab's path, where a landing must find it. Where
    /// none is offered, while another is opening and after a failure, which was reported, nothing opens; nor
    /// does a conversation that answers after the caller left, which would wait on the stack for whoever comes
    /// next.
    func message(_ booking: Booking) async {
        guard let routes,
              let userID = routes.identity.currentUserID,
              let conversation = await routes.messaging.conversation(for: booking, as: .booker),
              routes.identity.isStillCaller(userID, orDrop: "The conversation with a session's coach", logger: logger) else {
            return
        }
        routes.navigation.pushOnCoaches(ChatDestination(group: conversation))
    }

    /// Offers the cards' coaches to the fetch-ahead, in the order the cards stand; it asks only for the ones the
    /// session does not hold, none twice at a time.
    func preloadCoaches() {
        let agenda = agenda
        preloader.preload(coachesOf: agenda.waiting + agenda.upcoming + agenda.calledOff + agenda.past)
    }
}
