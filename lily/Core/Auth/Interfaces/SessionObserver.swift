import Foundation

/// Told by `SessionController` when the signed-in session is about to end and when it has ended, so state kept for the
/// app's lifetime on a user's behalf (stores, caches, connections) clears itself without `Core/Auth` having to name any
/// of it, and when one begins (a restore, a sign-in), for what must be decided before the new state is drawn.
/// `sessionWillEnd` runs while the user is still signed in, for a last request made on their behalf.
protocol SessionObserver: AnyObject {
    func sessionWillEnd() async
    /// The account-deleted end (the deletion contract): the backend's job already erased everything server-side and
    /// the tokens are dead, so an observer does only the local part of its last word. The default forwards to
    /// `sessionWillEnd()`, right for an observer whose last word never touches the network.
    func sessionWillEndWithoutNetwork() async
    func sessionDidEnd()
    /// The launch's check against the pool signed a user in that the cache did not have (a sign-in cut short
    /// between the pool's answer and the user's read; never a fresh install, whose keychain session is ended),
    /// told in the same turn as the state change, so nothing renders the state without it.
    func sessionDidRestore()
    /// A sign-in landed, told in the same turn as the state change, so nothing renders the state without it.
    /// `overShell` is whether the user was already inside the app as a guest, rather than on the landing;
    /// `isNewAccount` whether it is the first sign-in of a registration made in this process, rather than one into an
    /// account that existed.
    func sessionDidSignIn(overShell: Bool, isNewAccount: Bool)
}

extension SessionObserver {
    func sessionWillEnd() async {}
    func sessionWillEndWithoutNetwork() async { await sessionWillEnd() }
    func sessionDidRestore() {}
    func sessionDidSignIn(overShell: Bool, isNewAccount: Bool) {}
}
