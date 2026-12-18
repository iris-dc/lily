import Foundation

/// The notices of the inbox that lead somewhere without an answer: a booking's, a pack's and a group's change of
/// owner. Out of the main file, which is at the type-body limit.
extension InboxViewModel {
    /// The session a booking notice speaks of, on the Coaches tab, over the pane of the caller's side of the
    /// booking: Coaching for its coach, My sessions for the person who booked. The side is read off the notice's
    /// two parties (`BookingNoticePayload.side(of:)`), never off its kind: a new time is proposed and answered by
    /// either side. Nothing is fetched here: the pane reads its list again and the session's page its booking.
    func openBooking(for item: InboxItem) async {
        guard let booking = item.booking, openingItemID == nil else { return }
        openingItemID = item.id
        defer { openingItemID = nil }
        let role = booking.side(of: identity.currentUserID)
        await bookingNotices.open(for: role, bookingID: booking.bookingId, from: "notice \(item.id)")
    }

    /// The group an ownership notice names, on Home: the caller owns it now, so Mine holds it — reloaded once when the
    /// notice is newer than the list; a group Mine never learns reaches the popup. Neither the group nor that
    /// popup is for anyone but the caller who tapped.
    func openGroup(for item: InboxItem) async {
        guard let payload = item.groupOwnershipTransferred, openingItemID == nil else { return }
        openingItemID = item.id
        defer { openingItemID = nil }
        let asked = places.stand()
        if !myGroups.groups.contains(where: { $0.id == payload.groupId }) {
            await myGroups.reload()
        }
        guard places.isStillCaller(at: asked, orDrop: "Group \(payload.groupId) behind notice \(item.id)") else { return }
        guard let group = myGroups.groups.first(where: { $0.id == payload.groupId }) else {
            logger.warning(.inbox, "Notice \(item.id) names group \(payload.groupId), which Mine does not hold")
            errorCenter.report(AppError.groupNotFound)
            return
        }
        logger.info(.inbox, "Notice \(item.id) opened group \(group.id)")
        navigation.open(group: group)
    }

    /// The pane a pack's notice lands on for the caller, as the opener would land it now: Coaching for the
    /// pack's coach while the caller is one, My sessions for the person who asked (`PackNoticePayload.side(of:)`).
    func pane(for pack: PackNoticePayload) -> CoachesSegment {
        packNotices.pane(for: pack.side(of: identity.currentUserID))
    }

    /// What the notice's card says of its tap, for VoiceOver: that pane, in words.
    func openLabel(for pack: PackNoticePayload) -> String {
        packNotices.openLabel(for: pack.side(of: identity.currentUserID))
    }

    /// The pane the pack a notice speaks of stands on, on the Coaches tab; a pack has no page of its own.
    /// Nothing is fetched here: the pane reads its packs again.
    func openPack(for item: InboxItem) async {
        guard let pack = item.pack, openingItemID == nil else { return }
        openingItemID = item.id
        defer { openingItemID = nil }
        await packNotices.open(for: pack.side(of: identity.currentUserID), packID: pack.packId, from: "notice \(item.id)")
    }
}
