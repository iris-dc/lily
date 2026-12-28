import Foundation

#if DEBUG
/// The notices the backend sends about a change that used to be told to nobody, read off the mock coaches world
/// as it stands: a request that reached its start unanswered (to both sides, since neither acted), a request
/// that still waited when the person who asked took it back (to the coach, as a withdrawal), a proposed time
/// its proposer took back (to the side that was asked) and a pack request taken back (to the coach). The world
/// runs no timer and keeps no list of these: a lapse is met where `Booking.status(now:)` already reads it, by
/// the first look after the start. Each notice names whom it is written for. In a mock run that is the caller
/// only where nobody acted or the other person did: what the caller does is told to the other side, whose
/// inbox no run shows. What the backend told before these (an answer, a confirmed session called off, a close)
/// is the fixtures' to show and is not read off the world here.
nonisolated struct MockCoachingNotices {
    /// The world's bookings and packs as stored, the caller under its marker.
    let bookings: [Booking]
    let packs: [SessionPack]
    /// The proposed times that no longer wait, by booking id.
    let endedProposals: [String: [EndedProposal]]
    /// When a request was declined or taken back, by booking id.
    let withdrawnAt: [String: Date]

    /// Every notice earned by `now`, in the order things happened.
    func earned(at now: Date) -> [MockCoachingNotice] {
        let ofBookings = bookings.flatMap { booking -> [MockCoachingNotice] in
            lapse(of: booking, at: now) + requestTakenBack(booking, at: now) + timesTakenBack(of: booking)
        }
        let ofPacks = packs.compactMap { packRequestTakenBack($0, at: now) }
        return (ofBookings + ofPacks).sorted { ($0.at, $0.key) < ($1.at, $1.key) }
    }

    /// A request that reached its start unanswered: one notice to its coach and one to the person who asked,
    /// both at the start.
    private func lapse(of booking: Booking, at now: Date) -> [MockCoachingNotice] {
        guard booking.status(now: now) == .expired else { return [] }
        return [BookingRole.coach, .booker].map { side in
            MockCoachingNotice(key: "\(booking.id)#\(BookingEvent.expired.wireName)#\(side.wireName)",
                               recipientID: recipient(side, of: booking),
                               kind: .bookingExpired,
                               at: booking.startsAt,
                               booking: payload(of: booking, for: side))
        }
    }

    /// A request that still waited when the person who asked took it back: its coach is told of a withdrawal,
    /// never of a cancelled session, at the moment the world kept for it.
    private func requestTakenBack(_ booking: Booking, at now: Date) -> [MockCoachingNotice] {
        guard booking.isWithdrawnRequest else { return [] }
        return [MockCoachingNotice(key: "\(booking.id)#\(BookingEvent.withdrawn.wireName)",
                                   recipientID: booking.coachId,
                                   kind: .bookingWithdrawn,
                                   at: withdrawnAt[booking.id] ?? now,
                                   booking: payload(of: booking, for: .coach, cancelledBy: .booker))]
    }

    /// Every proposed time of the booking that its proposer took back: the side that was asked is told, with
    /// the time the session keeps and the one that was proposed.
    private func timesTakenBack(of booking: Booking) -> [MockCoachingNotice] {
        (endedProposals[booking.id] ?? []).compactMap { ended in
            guard ended.event == .timeWithdrawn, !ended.by.isUnknown else { return nil }
            let asked: BookingRole = ended.by == .coach ? .booker : .coach
            let told = payload(of: booking,
                               for: asked,
                               startsAt: ended.replacedStartsAt,
                               proposedStartsAt: ended.proposal.startsAt)
            return MockCoachingNotice(key: "\(booking.id)#\(BookingEvent.timeWithdrawn.wireName)#\(ended.proposal.id)",
                                      recipientID: recipient(asked, of: booking),
                                      kind: .bookingTimeWithdrawn,
                                      at: ended.at,
                                      booking: told)
        }
    }

    /// A pack request the person who asked took back before an answer: its coach is told.
    private func packRequestTakenBack(_ pack: SessionPack, at now: Date) -> MockCoachingNotice? {
        guard pack.status == .cancelled else { return nil }
        let told = PackNoticePayload(packId: pack.id,
                                     coachId: pack.coachId,
                                     bookerId: pack.bookerId,
                                     coachName: pack.coachName,
                                     bookerName: pack.bookerName,
                                     offerName: pack.offer.name,
                                     sessions: pack.sessions,
                                     price: pack.price,
                                     recipientRole: .coach)
        return MockCoachingNotice(key: "pack-\(pack.id)#\(PackEvent.cancelled.wireName)",
                                  recipientID: pack.coachId,
                                  kind: .packCancelled,
                                  at: pack.closedAt ?? now,
                                  pack: told)
    }

    private func recipient(_ side: BookingRole, of booking: Booking) -> String {
        side == .coach ? booking.coachId : booking.bookerId
    }

    /// The booking as a notice to `side` snapshots it; `startsAt` where the notice speaks of another start than
    /// the one the booking has now.
    private func payload(of booking: Booking,
                         for side: BookingRole,
                         startsAt: Date? = nil,
                         cancelledBy: BookingRole? = nil,
                         proposedStartsAt: Date? = nil) -> BookingNoticePayload {
        BookingNoticePayload(bookingId: booking.id,
                             coachId: booking.coachId,
                             coachName: booking.coachName,
                             bookerId: booking.bookerId,
                             bookerName: booking.bookerName,
                             offerName: booking.offer.name,
                             minutes: booking.offer.minutes,
                             startsAt: startsAt ?? booking.startsAt,
                             locationName: booking.locationName,
                             recipientRole: side,
                             cancelledBy: cancelledBy,
                             proposedStartsAt: proposedStartsAt)
    }
}

/// A notice the coaches world has earned: the key it is filed once under, the user it is written for as the
/// world stores them (the caller under its marker), what it says and when that happened.
nonisolated struct MockCoachingNotice: Hashable, Sendable {
    let key: String
    let recipientID: String
    let kind: InboxItemKind
    let at: Date
    var booking: BookingNoticePayload?
    var pack: PackNoticePayload?

    /// The notice as an item of its reader's inbox.
    func item(id: String, createdAt: Date) -> InboxItem {
        InboxItem(id: id, kind: kind, createdAt: createdAt, booking: booking, pack: pack)
    }
}

nonisolated extension MockInboxFixtures {
    /// Past every fixture's index, so a notice filed during the run sorts after all of them and after every
    /// earlier one of the run, as the backend's ULIDs do.
    private static let filedIndexBase = 1_000

    /// The id of the `sequence`-th notice filed during the run.
    static func filedItemID(_ sequence: Int) -> String {
        itemID(index: filedIndexBase + sequence)
    }
}
#endif
