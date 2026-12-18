import Foundation

/// The frame one write on a booking or on a pack runs in, shared by `BookingWriter` and `PackWriter`: both are
/// things two people hold, whose every write answers how the thing now stands. The write goes through the gate
/// (one `TRY_AGAIN` repeated, a failure logged and reported); a lost answer, and a refusal that says the screen
/// was stale, are settled by reading the thing back; whatever the backend answered, directly or on the read-back,
/// is kept for the caller the write was made for, landed or refused, with the word whether it is the write's own
/// doing; and the answer is `nil` unless the write landed. A caller who signed out or changed meanwhile gets
/// nothing and keeps nothing.
struct AnsweredWrite<Item> {
    let gate: WriteGate
    let identity: any IdentityProvider
    let logger: any Logging
    /// The read-back for the thing written to, handed where to put what it reads.
    let readBack: (@escaping (Item) -> Void) -> LostAnswer<Item>
    /// Where the thing goes as the backend now holds it, for the caller named. `isOwn` says the write's own
    /// sending answered it and it shows what the write meant to do: this write made it so. A thing read back,
    /// or answered as someone else left it, says how it stands and not since when.
    let keep: (_ item: Item, _ isOwn: Bool, _ userID: String) -> Void
    /// The write ended with nothing to keep after a failure that says nothing of its outcome, a cancellation
    /// among them: it may have landed all the same.
    var lost: () -> Void = {}

    /// `what` names the write in log lines, ids only ("Approving booking b1"); `intent` reads a thing the
    /// backend answered or that was read back and answers whether it shows what the write meant to do.
    func run(_ what: String, landedWhen intent: (Item) -> Bool, _ send: () async throws -> Item) async -> Item? {
        guard let userID = identity.currentUserID else { return nil }
        var fresh: Item?
        var isAnswer = false
        var isOpen = true
        let settler = readBack {
            fresh = $0
            isAnswer = false
        }
        let landed = await gate.run(what,
                                    settling: { error in
                                        isOpen = (error as? AppError).map(settler.leavesOutcomeUnknown) ?? true
                                        return await settler.settle(what, despite: error) { intent($0) }.isLanded
                                    },
                                    {
                                        fresh = try await send()
                                        isAnswer = true
                                    })
        guard let fresh else {
            if isOpen { lost() }
            return nil
        }
        guard identity.isStillCaller(userID, orDrop: "\(what) answer", logger: logger) else { return nil }
        keep(fresh, isAnswer && intent(fresh), userID)
        return landed ? fresh : nil
    }
}
