import Foundation

/// What became of a booking, as a `booking_update` row names it: the coach approved or declined the request, one
/// side called it off, one side proposed a new time and the other accepted or declined it or the proposer took it
/// back, or the coach wrote the session's notes. An event a newer backend sends is kept by name, and its row is
/// drawn as a plain line that still leads to the session.
nonisolated enum BookingEvent: WireNamedKind {
    case approved
    case declined
    case cancelled
    case timeProposed
    case timeAccepted
    case timeDeclined
    case timeWithdrawn
    case notes
    case unknown(String)

    static let known: [BookingEvent] = [.approved, .declined, .cancelled, .timeProposed, .timeAccepted, .timeDeclined,
                                        .timeWithdrawn, .notes]

    private static let approvedName = "approved"
    private static let declinedName = "declined"
    private static let cancelledName = "cancelled"
    private static let timeProposedName = "time_proposed"
    private static let timeAcceptedName = "time_accepted"
    private static let timeDeclinedName = "time_declined"
    private static let timeWithdrawnName = "time_withdrawn"
    private static let notesName = "notes"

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
        case .unknown: nil
        }
    }
}
