import Foundation

/// What a host taking somebody out of their own game answers, on either side of it.
nonisolated enum EventRemovalFailure: Equatable, Sendable, CaseIterable {
    /// The host took the caller out: `BANNED` on a join and on the accept of an older invite into the game, until
    /// the host invites them back.
    case removedByHost
    /// The person the host removes is not in the game any more (`NOT_A_PARTICIPANT` on a removal).
    case alreadyOut
    /// The game has begun: nobody is taken out of it any more (`EVENT_STARTED` on a removal).
    case gameBegan
}
