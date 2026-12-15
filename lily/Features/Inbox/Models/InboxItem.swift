import Foundation

/// Decodes the backend's `InboxItem` directly: same keys, same optionality. Ids are server ULIDs, so their string
/// order is their time order and the newest item is the last. Exactly one payload is present, the one `kind` names;
/// a kind this build does not know decodes with none and is hidden.
nonisolated struct InboxItem: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let kind: InboxItemKind
    let createdAt: Date
    let invite: InvitePayload?
    let reminder: ReminderPayload?
    let tournamentInvite: TournamentInvitePayload?
    let matchReminder: MatchReminderPayload?
    let eventInvite: EventInvitePayload?
    let eventCancelled: EventCancelledPayload?
    let groupOwnershipTransferred: GroupOwnershipTransferredPayload?
    /// What the twelve booking kinds carry: the session the notice is about and which side it was written for.
    let booking: BookingNoticePayload?
    /// What the five pack kinds carry: the pack of sessions the notice is about.
    let pack: PackNoticePayload?

    init(id: String,
         kind: InboxItemKind,
         createdAt: Date,
         invite: InvitePayload? = nil,
         reminder: ReminderPayload? = nil,
         tournamentInvite: TournamentInvitePayload? = nil,
         matchReminder: MatchReminderPayload? = nil,
         eventInvite: EventInvitePayload? = nil,
         eventCancelled: EventCancelledPayload? = nil,
         groupOwnershipTransferred: GroupOwnershipTransferredPayload? = nil,
         booking: BookingNoticePayload? = nil,
         pack: PackNoticePayload? = nil) {
        self.id = id
        self.kind = kind
        self.createdAt = createdAt
        self.invite = invite
        self.reminder = reminder
        self.tournamentInvite = tournamentInvite
        self.matchReminder = matchReminder
        self.eventInvite = eventInvite
        self.eventCancelled = eventCancelled
        self.groupOwnershipTransferred = groupOwnershipTransferred
        self.booking = booking
        self.pack = pack
    }

    /// Whether this build can draw the item: a known kind with its payload, of a feature the build carries.
    var isVisible: Bool { isVisible(coaches: AppConfig.FeatureFlags.coaches) }

    /// `coaches` says whether the build carries the coaches feature; without it a notice about a booking or a
    /// pack is drawn, counted and captioned no more than a kind the build does not know, since the pane it leads
    /// to is not there.
    func isVisible(coaches: Bool) -> Bool {
        switch kind {
        case .groupInvite: invite != nil
        case .eventReminder: reminder != nil
        case .tournamentInvite: tournamentInvite != nil
        case .matchReminder: matchReminder != nil
        case .eventInvite: eventInvite != nil
        case .eventCancelled: eventCancelled != nil
        case .groupOwnershipTransferred: groupOwnershipTransferred != nil
        case .bookingRequested, .bookingApproved, .bookingDeclined, .bookingCancelled, .bookingReminder,
             .bookingTimeProposed, .bookingTimeAccepted, .bookingTimeDeclined, .bookingNotes,
             .packRequested, .packApproved, .packDeclined, .packClosed,
             .bookingExpired, .bookingTimeWithdrawn, .packCancelled, .bookingWithdrawn:
            coaches && carriesItsCoachingPayload
        case .unknown: false
        }
    }

    /// Whether a notice of the coaches feature came with what it is about: a pack's with its pack, a booking's
    /// with its booking.
    private var carriesItsCoachingPayload: Bool {
        kind.packEvent == nil ? booking != nil : pack != nil
    }

    /// The invite this item carries, whichever kind, for the answer it is waiting for; `nil` for a reminder.
    var inviteAnswer: (any InviteAnswer)? {
        invite ?? tournamentInvite ?? eventInvite
    }

    /// The same invite after the caller answered it; anything else is returned as it is.
    func responding(_ status: InviteStatus, at date: Date) -> InboxItem {
        guard invite != nil || tournamentInvite != nil || eventInvite != nil else { return self }
        return InboxItem(id: id,
                         kind: kind,
                         createdAt: createdAt,
                         invite: invite?.responding(status, at: date),
                         reminder: reminder,
                         tournamentInvite: tournamentInvite?.responding(status, at: date),
                         matchReminder: matchReminder,
                         eventInvite: eventInvite?.responding(status, at: date),
                         eventCancelled: eventCancelled,
                         groupOwnershipTransferred: groupOwnershipTransferred,
                         booking: booking,
                         pack: pack)
    }
}

/// `group_invite`, `event_reminder`, `tournament_invite`, `match_reminder`, `event_invite`, `event_cancelled`,
/// `group_ownership_transferred`, one of the twelve notices about a booking (`booking_requested`,
/// `booking_approved`, `booking_declined`, `booking_cancelled`, `booking_reminder`, the four about a new time
/// `booking_time_proposed`, `booking_time_accepted`, `booking_time_declined` and `booking_time_withdrawn`,
/// `booking_notes`, `booking_expired` and `booking_withdrawn`) or one of the five about a pack of sessions
/// (`pack_requested`, `pack_approved`, `pack_declined`, `pack_closed`, `pack_cancelled`); anything else keeps
/// its name, so a page or a stream from a newer backend still decodes.
nonisolated enum InboxItemKind: WireNamedKind {
    case groupInvite
    case eventReminder
    case tournamentInvite
    case matchReminder
    case eventInvite
    case eventCancelled
    case groupOwnershipTransferred
    case bookingRequested
    case bookingApproved
    case bookingDeclined
    case bookingCancelled
    case bookingReminder
    /// One side proposed another time for the session; to the side that answers.
    case bookingTimeProposed
    /// The proposed time was taken, or turned down; to the side that proposed.
    case bookingTimeAccepted
    case bookingTimeDeclined
    /// The coach wrote the session's notes; to the person who booked.
    case bookingNotes
    /// Someone asked for a pack of sessions; to the coach.
    case packRequested
    /// The coach approved the pack, or declined it; to the person who asked.
    case packApproved
    case packDeclined
    /// One side closed a pack that ran; to the other.
    case packClosed
    /// A request reached its start unanswered; to both sides, since neither acted.
    case bookingExpired
    /// The proposer took a new time back; to the side that was asked.
    case bookingTimeWithdrawn
    /// The person who asked took a pack request back; to the coach.
    case packCancelled
    /// The person who asked took a request back while it still waited; to the coach. No session was called off.
    case bookingWithdrawn
    case unknown(String)

    static let known: [InboxItemKind] = [.groupInvite, .eventReminder, .tournamentInvite, .matchReminder,
                                         .eventInvite, .eventCancelled, .groupOwnershipTransferred,
                                         .bookingRequested, .bookingApproved, .bookingDeclined, .bookingCancelled,
                                         .bookingReminder, .bookingTimeProposed, .bookingTimeAccepted,
                                         .bookingTimeDeclined, .bookingNotes,
                                         .packRequested, .packApproved, .packDeclined, .packClosed,
                                         .bookingExpired, .bookingTimeWithdrawn, .packCancelled,
                                         .bookingWithdrawn]

    private static let groupInviteName = "group_invite"
    private static let eventReminderName = "event_reminder"
    private static let tournamentInviteName = "tournament_invite"
    private static let matchReminderName = "match_reminder"
    private static let eventInviteName = "event_invite"
    private static let eventCancelledName = "event_cancelled"
    private static let groupOwnershipTransferredName = "group_ownership_transferred"
    private static let bookingRequestedName = "booking_requested"
    private static let bookingApprovedName = "booking_approved"
    private static let bookingDeclinedName = "booking_declined"
    private static let bookingCancelledName = "booking_cancelled"
    private static let bookingReminderName = "booking_reminder"
    private static let bookingTimeProposedName = "booking_time_proposed"
    private static let bookingTimeAcceptedName = "booking_time_accepted"
    private static let bookingTimeDeclinedName = "booking_time_declined"
    private static let bookingNotesName = "booking_notes"
    private static let packRequestedName = "pack_requested"
    private static let packApprovedName = "pack_approved"
    private static let packDeclinedName = "pack_declined"
    private static let packClosedName = "pack_closed"
    private static let bookingExpiredName = "booking_expired"
    private static let bookingTimeWithdrawnName = "booking_time_withdrawn"
    private static let packCancelledName = "pack_cancelled"
    private static let bookingWithdrawnName = "booking_withdrawn"

    var wireName: String {
        switch self {
        case .groupInvite: Self.groupInviteName
        case .eventReminder: Self.eventReminderName
        case .tournamentInvite: Self.tournamentInviteName
        case .matchReminder: Self.matchReminderName
        case .eventInvite: Self.eventInviteName
        case .eventCancelled: Self.eventCancelledName
        case .groupOwnershipTransferred: Self.groupOwnershipTransferredName
        case .bookingRequested: Self.bookingRequestedName
        case .bookingApproved: Self.bookingApprovedName
        case .bookingDeclined: Self.bookingDeclinedName
        case .bookingCancelled: Self.bookingCancelledName
        case .bookingReminder: Self.bookingReminderName
        case .bookingTimeProposed: Self.bookingTimeProposedName
        case .bookingTimeAccepted: Self.bookingTimeAcceptedName
        case .bookingTimeDeclined: Self.bookingTimeDeclinedName
        case .bookingNotes: Self.bookingNotesName
        case .packRequested: Self.packRequestedName
        case .packApproved: Self.packApprovedName
        case .packDeclined: Self.packDeclinedName
        case .packClosed: Self.packClosedName
        case .bookingExpired: Self.bookingExpiredName
        case .bookingTimeWithdrawn: Self.bookingTimeWithdrawnName
        case .packCancelled: Self.packCancelledName
        case .bookingWithdrawn: Self.bookingWithdrawnName
        case .unknown(let name): name
        }
    }
}

/// Where an invite's answer stands. A status a newer backend sends is kept by name: the card shows neither buttons nor
/// caption for it, and the rest of the page is untouched.
nonisolated enum InviteStatus: WireNamedKind {
    case pending, accepted, declined
    case unknown(String)

    static let known: [InviteStatus] = [.pending, .accepted, .declined]

    private static let pendingName = "pending"
    private static let acceptedName = "accepted"
    private static let declinedName = "declined"

    var wireName: String {
        switch self {
        case .pending: Self.pendingName
        case .accepted: Self.acceptedName
        case .declined: Self.declinedName
        case .unknown(let name): name
        }
    }
}

/// The `invite` payload of a `group_invite` item: who asked the caller into which group, and where the answer stands.
nonisolated struct InvitePayload: Hashable, Codable, Sendable, InviteAnswer {
    let groupId: String
    let groupName: String
    let groupVisibility: GroupVisibility
    let inviterUserId: String
    let inviterName: String
    let status: InviteStatus
    let expiresAt: Date
    /// Present once the caller accepted or declined.
    let respondedAt: Date?

    init(groupId: String,
         groupName: String,
         groupVisibility: GroupVisibility,
         inviterUserId: String,
         inviterName: String,
         status: InviteStatus = .pending,
         expiresAt: Date,
         respondedAt: Date? = nil) {
        self.groupId = groupId
        self.groupName = groupName
        self.groupVisibility = groupVisibility
        self.inviterUserId = inviterUserId
        self.inviterName = inviterName
        self.status = status
        self.expiresAt = expiresAt
        self.respondedAt = respondedAt
    }

    func responding(_ status: InviteStatus, at date: Date) -> InvitePayload {
        InvitePayload(groupId: groupId,
                      groupName: groupName,
                      groupVisibility: groupVisibility,
                      inviterUserId: inviterUserId,
                      inviterName: inviterName,
                      status: status,
                      expiresAt: expiresAt,
                      respondedAt: date)
    }
}

/// The `reminder` payload of an `event_reminder` item: a snapshot of the game an hour before it starts.
nonisolated struct ReminderPayload: Hashable, Codable, Sendable {
    let eventId: String
    let title: String
    let locationName: String
    let startsAt: Date
    /// Only for a game hosted in a group.
    let groupName: String?

    init(eventId: String, title: String, locationName: String, startsAt: Date, groupName: String? = nil) {
        self.eventId = eventId
        self.title = title
        self.locationName = locationName
        self.startsAt = startsAt
        self.groupName = groupName
    }
}
