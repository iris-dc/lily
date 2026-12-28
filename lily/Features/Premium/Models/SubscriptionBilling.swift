import Foundation

/// Whether a subscription outlives the caller's account, as far as the app can tell. Apple bills it, and a deleted
/// account does not end it.
nonisolated enum SubscriptionBilling: Equatable, Sendable {
    /// The backend says the caller is no member, and the store account on this device holds no purchase of theirs.
    case none
    /// A member on the backend's record, or the store account here holds a subscription bought for the caller.
    case subscribed
    /// The backend has not answered for the caller and the device holds nothing of theirs: a member elsewhere,
    /// or nobody's.
    case unknown
}
