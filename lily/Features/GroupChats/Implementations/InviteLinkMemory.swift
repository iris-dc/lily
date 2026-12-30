import Foundation

/// `InviteLinkKeeping` for the app's lifetime, emptied whenever the session changes hands: at its end, and when a
/// sign-in or the launch's restore begins one, so no link answered to one person is shown to the next.
final class InviteLinkMemory: InviteLinkKeeping, SessionObserver {
    private var links: [String: URL] = [:]
    /// The chats whose reset the person asked for and nothing settled.
    private var owedResets: Set<String> = []

    func link(of chatID: String) -> URL? {
        links[chatID]
    }

    func keep(_ link: URL, of chatID: String) {
        links[chatID] = link
        owedResets.remove(chatID)
    }

    func forget(chatID: String) {
        links[chatID] = nil
    }

    func owesReset(of chatID: String) -> Bool {
        owedResets.contains(chatID)
    }

    func noteResetOwed(of chatID: String) {
        links[chatID] = nil
        owedResets.insert(chatID)
    }

    func settleReset(of chatID: String) {
        owedResets.remove(chatID)
    }

    func sessionDidEnd() {
        empty()
    }

    func sessionDidSignIn(overShell: Bool, isNewAccount: Bool) {
        empty()
    }

    func sessionDidRestore() {
        empty()
    }

    private func empty() {
        links = [:]
        owedResets = []
    }
}
