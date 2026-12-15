import Foundation

/// What became of a booking, as a `booking_update` row names it: the coach approved or declined the request, one
/// side called it off, one side proposed a new time and the other accepted or declined it or the proposer took it
/// back, the coach wrote the session's notes, the request reached its start unanswered, or the person who asked
/// took it back while it waited. An event a newer backend sends is kept by name, and its row is drawn as a
/// plain line that still leads to the session.
nonisolated enum BookingEvent: WireNamedKind {
    case approved
    case declined
    case cancelled
    case timeProposed
    case timeAccepted
    case timeDeclined
    case timeWithdrawn
    case notes
    /// The request reached its start unanswered. Nobody did it: the row stands in the booker's name.
    case expired
    /// The person who asked took the request back while it still waited: a withdrawal, no session called off.
    case withdrawn
    case unknown(String)

    static let known: [BookingEvent] = [.approved, .declined, .cancelled, .timeProposed, .timeAccepted, .timeDeclined,
                                        .timeWithdrawn, .notes, .expired, .withdrawn]

    private static let approvedName = "approved"
    private static let declinedName = "declined"
    private static let cancelledName = "cancelled"
    private static let timeProposedName = "time_proposed"
    private static let timeAcceptedName = "time_accepted"
    private static let timeDeclinedName = "time_declined"
    private static let timeWithdrawnName = "time_withdrawn"
    private static let notesName = "notes"
    private static let expiredName = "expired"
    private static let withdrawnName = "withdrawn"

    var wireName: String {
        switch self {
        case .approved: Self.approvedName
        case .declined: Self.declinedName
        case .cancelled: Self.cancelledName
        case .timeProposed: Self.timeProposedName
        case .timeAccepted: Self.timeAcceptedName
        case .timeDeclined: Self.timeDeclinedName
        case .timeWithdrawn: Self.timeWithdrawnName
        case .notes: Self.notesName
        case .expired: Self.expiredName
        case .withdrawn: Self.withdrawnName
        case .unknown(let name): name
        }
    }

    /// The session's time and place are settled by it: an approval, and a new time the other side accepted. Its
    /// row says where the two meet.
    var settlesTheSession: Bool { self == .approved || self == .timeAccepted }

    /// What happened, as the caption of a conversation's card and of an inbox notice; `nil` for an event this
    /// build cannot name.
    var title: String? {
        switch self {
        case .approved: AppBranding.Coaches.Notice.approvedTitle
        case .declined: AppBranding.Coaches.Notice.declinedTitle
        case .cancelled: AppBranding.Coaches.Notice.cancelledTitle
        case .timeProposed: AppBranding.Coaches.BookingUpdate.timeProposedTitle
        case .timeAccepted: AppBranding.Coaches.BookingUpdate.timeAcceptedTitle
        case .timeDeclined: AppBranding.Coaches.BookingUpdate.timeDeclinedTitle
        case .timeWithdrawn: AppBranding.Coaches.BookingUpdate.timeWithdrawnTitle
        case .notes: AppBranding.Coaches.BookingUpdate.notesTitle
        case .expired: AppBranding.Coaches.BookingUpdate.expiredTitle
        case .withdrawn: AppBranding.Coaches.BookingUpdate.withdrawnTitle
        case .unknown: nil
        }
    }
}
