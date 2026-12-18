import Foundation

/// `BookingWordGating` over the app's stays: the one place that decides whether a copy is too old to write on,
/// and what a cancel's question comes to once its booking moved.
struct BookingWordGate: BookingWordGating {
    let stays: AppStays
    let errorCenter: ErrorCenter
    let logger: any Logging

    var stay: Int { stays.current }

    /// The copy is held against the stay the word is given in, not the one the app is in once a read has
    /// answered: one read after the word is no older than the word, wherever the scene went meanwhile.
    func standing(of asked: Booking, about word: BookingWord, in holder: any BookingHolding) async -> BookingStanding {
        let asking = stay
        if let held = holder.copy(of: asked.id), !held.isNoOlder(than: asking) {
            logger.debug(.coaches, "Booking \(asked.id) was read before the app's last return; it is read before the word on it")
            await holder.read(asked.id)
        }
        guard let held = holder.copy(of: asked.id) else {
            logger.warning(.coaches, "Booking \(asked.id) is held by its screen no more; nothing is written on it")
            return .gone
        }
        guard held.isNoOlder(than: asking) else {
            logger.warning(.coaches, "Booking \(asked.id) was not read since the app's return; nothing is written on it")
            return .unread
        }
        return held.booking.standsAs(asked, about: word) ? .stands(held.booking) : .moved(held.booking)
    }

    func asksAgain(toCancel fresh: Booking, after asked: Booking, at moment: Date) -> Bool {
        let outcome = MovedCancel(of: asked, movedTo: fresh, at: moment)
        logger.warning(.coaches, "Booking \(asked.id) changed behind its cancel's question: \(outcome.rawValue)")
        if outcome == .told { errorCenter.report(AppError.tryAgain) }
        return outcome == .askedAgain
    }
}

/// What a cancel's question comes to once its booking moved behind it, in the words of the line that says so.
private enum MovedCancel: String {
    case askedAgain = "the question is put again"
    case told = "it moved in time, and the caller is told to look again"
    case dropped = "nothing is left to cancel"

    init(of asked: Booking, movedTo fresh: Booking, at moment: Date) {
        if !fresh.canCancel(now: moment) {
            self = .dropped
        } else {
            self = fresh.status == asked.status ? .told : .askedAgain
        }
    }
}
