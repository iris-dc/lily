import Foundation
import Observation

/// My sessions: the caller's bookings from the bookings store, laid out as an agenda, the cancel of one, and
/// where its cards lead. The store is the truth and reloads on its own rules; a cancel goes through the booking
/// writer, which puts the answer back into the store, so the row moves to the past ones without a reload. A
/// cancel asks first, a request's withdrawal as a confirmed session's: a card is one tap target, and a tap that
/// meant the card must call nothing off. The answer holds for the booking as it stood when asked, by the rule
/// every word on a booking goes by (`BookingWordGating`): a copy from before the app's last return is read
/// first. A card opens the session's own page and the conversation with its coach, both on the tab's stack; a
/// conversation that answers after the caller left, or moved on from the pane, opens nothing (`PlaceKeeping`).
/// The cards' coaches are fetched ahead, so a coach's page, reached from a card's session, opens whole. What was called
/// off and what is over stand folded to their headings until the caller opens one; how each stands is kept
/// here, so a section stays as it was left for as long as the pane does.
@Observable
final class MySessionsViewModel {
    /// What the cards' ways out run on: who opens the conversation with a coach, whether one that was waited
    /// for may still open, and the stack the pages go on.
    struct Routes {
        let messaging: any SessionMessaging
        let places: any PlaceKeeping
        let navigation: AppNavigation
    }

    /// The booking whose cancel waits for the caller's word: a confirmed session, or a request to withdraw.
    var confirmation: Booking?
    /// The bookings a cancel is out for. Their buttons stay as they are; a second tap is dropped.
    private(set) var cancelling: Set<String> = []
    /// How the folding sections stand; one that was never touched is folded.
    private var folds: [FoldedSessions: ListFold] = [:]

    private let store: any BookingsStore
    private let writer: any BookingWriting
    private let words: any BookingWordGating
    private let logger: any Logging
    private let preloader: any CoachPreloading
    private let now: () -> Date
    /// `nil` for a list that leads nowhere: its cards offer no conversation and open nothing.
    private let routes: Routes?

    init(store: any BookingsStore,
         writer: any BookingWriting,
         words: any BookingWordGating,
         logger: any Logging,
         preloader: any CoachPreloading = NoOpCoachPreloader(),
         now: @escaping () -> Date = { .now },
         routes: Routes? = nil) {
        self.store = store
        self.writer = writer
        self.words = words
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

    /// The row's cancel: nothing is sent before the caller's word, for a request the coach has not answered as
    /// for a confirmed session (`SessionCancelQuestion` words the two). Nothing is asked of a booking that can
    /// no longer be cancelled, nor while its cancel is out.
    func askToCancel(_ booking: Booking) {
        guard canCancel(booking) else { return }
        confirmation = booking
    }

    /// The caller's word on the question, which holds for the booking the question named: `asked`, as it stood
    /// then. The store's copy is held against it by the rule every such word goes by: one from before the
    /// app's last return is read first, and one the store holds otherwise by now (approved, called off or moved
    /// behind the question), or no longer holds, is not called off on that word. The question is put again
    /// only where its words changed, a request that became a session; where the session moved in time the
    /// caller is told and the card shows it there, so a cancel is a new tap; where nothing is left to cancel
    /// the list already shows it. One that still stands as asked is cancelled through the writer, also past
    /// its start: the backend's refusal says what happened, and the writer reports a failure and keeps the
    /// store right either way.
    func cancel(_ asked: Booking) async {
        guard cancelling.insert(asked.id).inserted else { return }
        let standing = await words.standing(of: asked, about: .booking, in: store)
        if case .stands(let booking) = standing, await writer.cancel(booking) == nil {
            logger.debug(.coaches, "Booking \(booking.id) was not cancelled; the row stays as the store has it")
        }
        cancelling.remove(asked.id)
        guard case .moved(let fresh) = standing else { return }
        confirmation = nil
        if words.asksAgain(toCancel: fresh, after: asked, at: now()) { askToCancel(fresh) }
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
    /// does a conversation that answers after the caller's session, which would wait on the stack for whoever
    /// comes next, or after the caller moved on from the pane, over whatever they opened meanwhile.
    func message(_ booking: Booking) async {
        guard let routes else { return }
        let asked = routes.places.stand()
        guard asked.userID != nil,
              let conversation = await routes.messaging.conversation(for: booking, as: .booker),
              routes.places.stillStands(asked, orDrop: "The conversation about booking \(booking.id)") else { return }
        routes.navigation.pushOnCoaches(ChatDestination(group: conversation))
    }

    /// Offers the coaches of the cards that are drawn to the fetch-ahead, in the order the cards stand; it asks
    /// only for the ones the session does not hold, none twice at a time. A folded section draws no card.
    func preloadCoaches() {
        let agenda = agenda
        let folded = FoldedSessions.allCases.flatMap { shown($0, in: agenda) }
        preloader.preload(coachesOf: agenda.waiting + agenda.upcoming + folded)
    }
}

/// "Called off" and "Past": folded to their headings at first, then a batch of their sessions at a time.
extension MySessionsViewModel {
    private static var folded: ListFold {
        ListFold(batch: AppConfig.Coaches.foldedSessionsBatch, startsClosed: true)
    }

    /// How a folding section stands: closed, or open on so many of its sessions.
    func fold(of section: FoldedSessions) -> ListFold {
        folds[section] ?? Self.folded
    }

    /// The sessions of a folding section whose cards are drawn: none while it is folded.
    func shown(_ section: FoldedSessions) -> [Booking] {
        shown(section, in: agenda)
    }

    /// The same of an agenda already in hand: a render lays the bookings out once and asks every section of it.
    func shown(_ section: FoldedSessions, in agenda: SessionsAgenda) -> [Booking] {
        fold(of: section).visible(of: agenda.bookings(in: section))
    }

    /// Which cards the folding sections draw, section by section, by the bookings' ids: what a section that is
    /// opened, folded, shown longer or shorter is animated on, as a card's leaving is on the agenda's own cards.
    func foldedCards(in agenda: SessionsAgenda) -> [[String]] {
        FoldedSessions.allCases.map { shown($0, in: agenda).map(\.id) }
    }

    /// The heading's tap: opens the section on its first sessions, or folds it again.
    func toggle(_ section: FoldedSessions) {
        change(section) { $0.toggle() }
    }

    func showMore(of section: FoldedSessions) {
        change(section) { $0.showMore() }
    }

    func showLess(of section: FoldedSessions) {
        change(section) { $0.showLess() }
    }

    /// Cards that come into view have their coaches fetched ahead, as the ones drawn from the start have.
    private func change(_ section: FoldedSessions, _ apply: (inout ListFold) -> Void) {
        apply(&folds[section, default: Self.folded])
        preloadCoaches()
    }
}
