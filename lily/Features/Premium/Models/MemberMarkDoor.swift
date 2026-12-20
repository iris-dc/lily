import Foundation

/// Whether a subscriber's chip on a profile is a way to the offer for whoever looks at it: on someone else's
/// profile, for a signed-in caller the backend has answered is no member. Before that answer the chip is only a
/// mark, so nobody is offered what they may already have; a guest has no account to subscribe.
nonisolated enum MemberMarkDoor {
    static func isOpen(isSelf: Bool, isSignedIn: Bool, viewer: PremiumState?) -> Bool {
        guard !isSelf, isSignedIn, let viewer else { return false }
        return !viewer.premium
    }
}
