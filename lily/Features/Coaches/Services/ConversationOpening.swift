import Foundation

/// The wait every screen of the feature makes before it shows a conversation: the place is taken as the caller
/// asks, and what opens is theirs only where they still stand there once it answers (`PlaceKeeping`).
extension PlaceKeeping {
    /// The conversation `open` answers, for the caller who asked and where they asked. `nil` when none opened
    /// (none is offered, another is opening, or the start failed, which was reported), and when it answered
    /// after the caller's session or after they moved on, which the line naming `what` says. `refusingGuests`
    /// asks nothing for a guest: the surfaces a guest can reach turn them away before the wait.
    func conversation(_ what: String,
                      refusingGuests: Bool = false,
                      _ open: () async -> SportGroup?) async -> SportGroup? {
        let asked = stand()
        if refusingGuests, asked.userID == nil { return nil }
        guard let conversation = await open(), stillStands(asked, orDrop: what) else { return nil }
        return conversation
    }
}
