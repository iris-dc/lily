import Foundation

/// A screen's own copy of a booking, as the rule for a word on it asks for it: the session page's booking, a
/// row of My sessions or of the Coaching pane. On the main actor by name, since the bookings store's interface
/// inherits it and is conformed to outside this module.
@MainActor
protocol BookingHolding: AnyObject {
    /// The copy held now, with the stay of the app it was read in; `nil` where none is held.
    func copy(of bookingID: String) -> BookingCopy?
    /// Reads the booking again (`GET /api/bookings/{id}`), aloud, and takes the answer in place of the copy.
    func read(_ bookingID: String) async
}

/// The one rule for a write that is the caller's word on a booking: a cancel, a decline, an approval, an answer
/// to a proposed time, from the session's page and from the lists alike. The word is for the booking as the
/// caller saw it. What happened to it while the app was in the background reached the screen by no notice, so
/// a copy from before the app's last return is read first, and so is one the screen was handed and has not
/// read itself; nothing is written when that read fails, nor on a booking that no longer stands as the caller
/// saw it. A copy read once the word was given is no older than the word, wherever the scene went while the
/// read was out. Nothing is read on the return itself: only a word asks.
protocol BookingWordGating {
    /// The stay the app is in: what a screen stamps a copy with as it asks the backend for it.
    var stay: Int { get }

    /// How `asked`, the booking as the caller saw it at the tap or when the question they answered was raised,
    /// stands in `holder` for a word `about` it.
    func standing(of asked: Booking, about word: BookingWord, in holder: any BookingHolding) async -> BookingStanding

    /// What becomes of a cancel's question whose booking moved behind it, to `fresh`. The question is put again
    /// only where its words change, a request that became a session: `true`. Where the same words would name
    /// another time the caller is told to look again, through the popup, and where nothing is left to cancel
    /// the screen already shows why: `false`, and a cancel is a new tap on what the screen then shows.
    func asksAgain(toCancel fresh: Booking, after asked: Booking, at moment: Date) -> Bool
}
