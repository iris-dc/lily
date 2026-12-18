import SwiftUI

/// A session's row in the conversation of the two: the request as its card, what became of it as an update's
/// card, and an update this build cannot name as the plain centred line. Each opens the session's own page over
/// the pane of the side the reader is on: the row tells, or the booking's other rows where it does not, or what
/// the app holds of the caller's bookings and coach where the room has none (`BookingSideReader`). The card of
/// a session whose time is settled (an approval, a new time accepted) hands its place to Maps as the session's
/// page does, and its calendar control raises the system's editor, filled in from the row: the row's one
/// sheet, beside the transcript's own.
struct BookingRowView: View {
    let message: ChatMessage
    let booking: BookingRef
    let viewModel: ChatViewModel
    let dependencies: AppDependencies
    @State private var isAddingToCalendar = false

    private var isOwn: Bool { message.isSent(by: dependencies.identity.currentUserID) }

    /// A row that settled the session, which a later row of the room called off or moved; read from the room
    /// only for such a row, so no other row is redrawn when a message lands.
    private var isSuperseded: Bool {
        booking.event?.settlesTheSession == true && viewModel.room.messages.supersede(message)
    }

    var body: some View {
        // Drawn again as each minute starts, so a confirmed card's controls leave when its session ends.
        TimelineView(.everyMinute) { _ in content }
            .sheet(isPresented: $isAddingToCalendar) {
                if let draft = booking.calendarDraft(with: viewModel.group.counterpart?.displayName) {
                    dependencies.calendarEditor.editor(for: draft)
                }
            }
    }

    @ViewBuilder private var content: some View {
        if message.kind == .bookingRequested {
            BookingRequestCard(message: message, booking: booking, isOwn: isOwn, now: viewModel.now(), onOpen: open)
        } else if booking.updateTitle != nil {
            BookingUpdateCard(message: message,
                              booking: booking,
                              isOwn: isOwn,
                              isSuperseded: isSuperseded,
                              now: viewModel.now(),
                              onOpen: open,
                              onCalendar: { isAddingToCalendar = true })
        } else {
            SystemMessageRow(message: message, viewModel: viewModel, onTap: open, places: dependencies.places) { _ in }
        }
    }

    private func open() {
        let role = dependencies.bookingSides.side(reading: message, among: viewModel.room.messages)
        Task { await dependencies.bookingNotices.openCard(for: role, bookingID: booking.bookingId) }
    }
}
