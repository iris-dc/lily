import Observation

/// A flag that stands for a moment: raised, it comes down by itself once its time has passed. A raise while it
/// stands starts the moment again, and the earlier raise's timer ends nothing. Copy's "Copied" on a link's sheet
/// is one. Observable so a screen can follow `isRaised`.
@Observable
final class MomentaryFlag {
    private(set) var isRaised = false

    private let duration: Duration
    private let sleep: Sleep
    /// Counts the raises, so an earlier raise's timer does not lower the flag a later one holds up.
    private var raises = 0

    init(lasting duration: Duration, sleep: @escaping Sleep = systemSleep) {
        self.duration = duration
        self.sleep = sleep
    }

    /// Raises the flag and returns when this raise's moment is over; the flag is down then unless a later raise
    /// still holds it up. A cancelled caller's moment is over at once.
    func raise() async {
        raises += 1
        let raise = raises
        isRaised = true
        try? await sleep(duration)
        if raise == raises { isRaised = false }
    }
}
