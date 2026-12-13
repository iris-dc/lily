import Foundation

/// The frame one write on a booking or on a pack runs in, shared by `BookingWriter` and `PackWriter`: both are
/// things two people hold, whose every write answers how the thing now stands. The write goes through the gate
/// (one `TRY_AGAIN` repeated, a failure logged and reported); a lost answer, and a refusal that says the screen
/// was stale, are settled by reading the thing back; whatever the backend answered, directly or on the read-back,
/// is kept for the caller the write was made for, landed or refused; and the answer is `nil` unless the write
/// landed. A caller who signed out or changed meanwhile gets nothing and keeps nothing.
struct AnsweredWrite<Item> {
    let gate: WriteGate
    let identity: any IdentityProvider
    let logger: any Logging
    /// The read-back for the thing written to, handed where to put what it reads.
    let readBack: (@escaping (Item) -> Void) -> LostAnswer<Item>
    /// Where the thing goes as the backend now holds it, for the caller named.
    let keep: (Item, String) -> Void

    /// `what` names the write in log lines, ids only ("Approving booking b1"); `intent` reads a thing that was
    /// read back and answers whether it shows what the write meant to do.
    func run(_ what: String, landedWhen intent: (Item) -> Bool, _ send: () async throws -> Item) async -> Item? {
        guard let userID = identity.currentUserID else { return nil }
        var fresh: Item?
        let settler = readBack { fresh = $0 }
        let landed = await gate.run(what,
                                    settling: { error in await settler.settle(what, despite: error) { intent($0) }.isLanded },
                                    { fresh = try await send() })
        guard let fresh, identity.isStillCaller(userID, orDrop: "\(what) answer", logger: logger) else { return nil }
        keep(fresh, userID)
        return landed ? fresh : nil
    }
}
