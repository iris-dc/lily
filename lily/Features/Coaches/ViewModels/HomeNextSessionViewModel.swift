import SwiftUI

/// The caller's next session as Home shows it above its lists: the earliest confirmed session that has not ended
/// at the moment Home names, read from the bookings store, which Home preloads and which redraws the card when a
/// load or a write changes it. The card opens the session's page on the Coaches tab, over My sessions; its
/// Message opens the conversation with the coach on Home's own stack. A guest has no session, and a build
/// without the Coaches tab shows none.
final class HomeNextSessionViewModel {
    private let store: any BookingsStore
    private let identity: any IdentityProvider
    private let messaging: any SessionMessaging
    private let navigation: AppNavigation
    private let logger: any Logging

    init(store: any BookingsStore,
         identity: any IdentityProvider,
         messaging: any SessionMessaging,
         navigation: AppNavigation,
         logger: any Logging) {
        self.store = store
        self.identity = identity
        self.messaging = messaging
        self.navigation = navigation
        self.logger = logger
    }

    /// The session the card shows at `moment`; `nil` hides the card.
    func booking(at moment: Date) -> Booking? {
        guard navigation.shows(.coaches), identity.currentUserID != nil else { return nil }
        return SessionsAgenda(bookings: store.bookings, now: moment).next
    }

    /// Whether the card offers the conversation with the session's coach: chat can be pulled from a build, and
    /// an account that is gone takes no message.
    func offersMessage(for booking: Booking) -> Bool {
        messaging.offersChat(for: booking, as: .booker)
    }

    /// Lands on My sessions with the session's page alone over it: Back leads to the caller's other sessions.
    func open(_ booking: Booking) {
        guard navigation.shows(.coaches) else { return }
        navigation.showCoaches(.mySessions, pushing: SessionDestination(booking: booking, role: .booker))
        logger.info(.coaches, "Session \(booking.id) opened from Home")
    }

    /// Opens the conversation with the session's coach as a page on Home's stack. Where none is offered, while
    /// another is opening and after a failure, which was reported, nothing opens. Nor does a conversation that
    /// answers after the caller left, which would wait on Home for whoever comes next, or after they moved on
    /// from the card: it would pull them back to Home and lower the sheet they opened. It stands in Chats.
    func message(_ booking: Booking) async {
        guard let userID = identity.currentUserID,
              let conversation = await messaging.conversation(for: booking, as: .booker),
              identity.isStillCaller(userID, orDrop: "The conversation with a session's coach", logger: logger) else { return }
        guard showsHomeRoot else {
            logger.debug(.coaches, "Conversation \(conversation.id) answered after the caller moved on from Home; not opened")
            return
        }
        navigation.openInHome(ChatDestination(group: conversation))
    }

    /// Whether the caller looks at what the card stands on: Home's tab, its stack at the root, no profile over it.
    private var showsHomeRoot: Bool {
        navigation.selectedTab == .home && navigation.homePath.isEmpty && !navigation.isProfilePresented
    }
}
