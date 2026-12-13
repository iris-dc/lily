import Foundation

/// What the notes of a finished session take from the composition root.
extension AppDependencies {
    /// The sheet a coach writes, edits or removes a session's notes on: it opens on the notes `booking` carries
    /// and writes through the booking writer, which tells the caller's bookings and every sibling screen;
    /// `onWritten` hands what a write left of the notes to the section that raised the sheet.
    func makeSessionNotesViewModel(for booking: Booking,
                                   onWritten: @escaping (SessionNotesWrite) -> Void) -> SessionNotesViewModel {
        SessionNotesViewModel(booking: booking, writer: bookingWriter, logger: logger, onWritten: onWritten)
    }
}
