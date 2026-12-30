import Foundation

/// What a session's own page and the cards that open it take from the composition root.
extension AppDependencies {
    /// The rule every write that is the caller's word on a booking goes by, from a session's page, My sessions
    /// and the Coaching pane alike, over the app's stays.
    var bookingWords: any BookingWordGating {
        BookingWordGate(stays: stays, errorCenter: errorCenter, logger: logger)
    }

    /// The system's calendar editor, which a page presents as a sheet for a session's "Add to calendar".
    var calendarEditor: some CalendarEditing { SystemCalendarEditor(logger: logger) }

    /// What opens the conversation with the other side of a booking and writes there, one thing at a time per
    /// screen.
    func makeSessionMessenger() -> any SessionMessaging {
        SessionMessenger(conversations: makeConversationStarter(), sender: makeRoomMessageSender(), logger: logger)
    }

    /// What sends a message into a room for a screen that is not the room's chat, into the cache, the list, the
    /// unread set and the subscriptions a chat's own sends reach.
    func makeRoomMessageSender() -> any RoomMessageSending {
        RoomMessageSender(repository: chatRepository,
                          identity: identity,
                          cache: chatHistory,
                          activity: myGroups,
                          catchUp: groups.catchUp,
                          realtime: realtime,
                          unread: unreadCenter,
                          errorCenter: errorCenter,
                          logger: logger)
    }

    /// A session's own page. It starts from the opener's copy of the booking, else from the caller's bookings,
    /// which hold what they booked; a coach's session opened by its id alone waits for its read. What it opens
    /// over itself, the conversation with the other side and the page of free starts for a new time, it pushes
    /// on the tab's path; the destination of the second carries the way back to this page for the booking as
    /// that page leaves it (`makeNewTimeViewModel`).
    func makeSessionPageViewModel(for destination: SessionDestination) -> SessionPageViewModel {
        SessionPageViewModel(destination: destination,
                             starting: destination.preview ?? myBookings.booking(id: destination.bookingID),
                             repository: bookingRepository,
                             writer: bookingWriter,
                             messaging: makeSessionMessenger(),
                             identity: identity,
                             changes: coachChanges,
                             words: bookingWords,
                             errorCenter: errorCenter,
                             logger: logger,
                             places: places,
                             onConversation: { [navigation] in navigation.pushOnCoaches(ChatDestination(group: $0)) },
                             onNewTime: { [navigation] in navigation.pushOnCoaches($0) })
    }
}
