import Foundation

/// Where a notice about a pack of sessions leads, whichever way it arrived: an inbox card, a tapped notification
/// or the pack's card in a conversation. A pack has no page of its own: the notice lands on the pane the pack
/// stands on for its reader, the Coaching pane for the pack's coach and My sessions for the person who asked.
protocol PackNoticeOpening {
    /// The pane a tap lands on for a reader on `role`'s side, as the caller's coach stands now: Coaching for
    /// the coach's side of a caller who is a coach, My sessions for everyone else. A card and a notice say it
    /// of their tap, and the landing asks the same once it has settled the caller's coach.
    func pane(for role: BookingRole) -> CoachesSegment

    /// `role` is the reader's side of the pack; `source` names what asked, for the log. `tellingTheLists` says
    /// whether the pack moved, so the coaches' lists and the packs are to read again: a notice is such news, a
    /// card that stands in a conversation is not.
    func open(for role: BookingRole, packID: String, from source: String, tellingTheLists: Bool) async
}

extension PackNoticeOpening {
    /// A notice that says a pack moved.
    func open(for role: BookingRole, packID: String, from source: String) async {
        await open(for: role, packID: packID, from: source, tellingTheLists: true)
    }

    /// The tap on a pack's card in the conversation `userID` reads. The card stands there whatever became of
    /// the pack since: it is no news, and the coaches' lists are left as they are.
    func openCard(of pack: PackRef, readBy userID: String?) async {
        await open(for: pack.side(of: userID), packID: pack.packId, from: "a conversation", tellingTheLists: false)
    }

    /// What VoiceOver says a tap opens for a reader on `role`'s side: the pane it lands on, in words.
    func openLabel(for role: BookingRole) -> String {
        AppBranding.Coaches.PackUpdate.open(pane(for: role))
    }
}
