import Foundation

/// What the delete-account flow asks of Premium before the confirm.
protocol SubscriptionBillingReading: AnyObject {
    /// What is known now; never "none" for a caller nobody has read.
    var billing: SubscriptionBilling { get }
    /// Looks at what the store account on this device holds for the caller and, where the backend has not
    /// answered for them yet, asks it. A failure leaves the answer unknown.
    func readBilling() async
    /// Raises the store's own page where a subscription is cancelled.
    func manage() async throws
}
