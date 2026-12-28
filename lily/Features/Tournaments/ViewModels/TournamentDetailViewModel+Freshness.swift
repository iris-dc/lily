import Foundation

/// When the detail on screen is read again. A live event reaches it only through a room the app holds subscribed,
/// and none while the app is away, so the detail does not wait for one: it is read on its first appearance and
/// whenever the screen asks while its copy is owed a read (`ReadStamp`), which is after a tournament changed
/// elsewhere, after the app was in the background, and once the copy is older than the lists' TTL.
extension TournamentDetailViewModel {
    /// What a read asked for now is stamped with.
    var occasion: ReadStamp {
        ReadStamp(version: changes.version, stay: stay(), at: now())
    }

    /// The view's one entry, run on each of its occasions: the first appearance and every later one, a tournament
    /// change recorded anywhere (a live room event, a sibling screen), the app on the screen again, the reader
    /// turning to another segment or a match. It reads when nothing is loaded or the copy is owed a read. A change
    /// this screen made itself is acknowledged in `accept`, so the write's own answer costs no second request (the
    /// room's live event about it, where one arrives after the answer, is a change like any other and is read); a
    /// gone tournament asks for nothing more. A read the keyed task cancelled (a push over the detail) settled nothing, so it is owed
    /// again on return; a reported failure stays acknowledged until the next occasion (Try again and the pull
    /// cover it), the TTL counting from the attempt.
    func loadIfNeeded() async {
        announceOpening()
        let occasion = occasion
        guard !isGone, let reason = owedReadReason(at: occasion) else { return }
        if detail != nil { logger.debug(.tournaments, "Tournament \(destination.id) is read again: \(reason)") }
        let previous = acknowledged
        acknowledged = occasion
        let settled = await load()
        if !settled, acknowledged == occasion { acknowledged = previous }
    }

    /// The detail on screen is the backend's answer as of now: an own write's, or the word that it is gone.
    func acknowledgeNow() {
        acknowledged = occasion
    }

    private func owedReadReason(at occasion: ReadStamp) -> String? {
        guard detail != nil, let acknowledged else { return "nothing read yet" }
        return acknowledged.staleness(at: occasion)
    }
}
