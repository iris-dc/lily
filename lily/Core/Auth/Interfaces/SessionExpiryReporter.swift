import Foundation

/// Tells the composition root, once per lost session, that no token will be had for it any more: the pool holds
/// no session or refused to refresh the token, or the backend refused the token the pool had just refreshed. The
/// root decides what ends. A role of its own rather than a hook on `AuthTokenProvider`, so the token read stays a
/// plain read and its fakes need no closure.
protocol SessionExpiryReporter: AnyObject {
    var onSessionExpired: () -> Void { get set }
}
