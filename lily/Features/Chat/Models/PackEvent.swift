import Foundation

/// What became of a pack of sessions, as a `pack_update` row names it: a person asked the coach for it, the coach
/// approved or declined the request, the person took it back, or either side closed a pack that ran. An event a
/// newer backend sends is kept by name, and its row is drawn as a plain line that leads nowhere.
nonisolated enum PackEvent: WireNamedKind {
    case requested
    case approved
    case declined
    case cancelled
    case closed
    case unknown(String)

    static let known: [PackEvent] = [.requested, .approved, .declined, .cancelled, .closed]

    private static let requestedName = "requested"
    private static let approvedName = "approved"
    private static let declinedName = "declined"
    private static let cancelledName = "cancelled"
    private static let closedName = "closed"

    var wireName: String {
        switch self {
        case .requested: Self.requestedName
        case .approved: Self.approvedName
        case .declined: Self.declinedName
        case .cancelled: Self.cancelledName
        case .closed: Self.closedName
        case .unknown(let name): name
        }
    }

    /// What happened, as the caption of a conversation's card and of an inbox notice; `nil` for an event this
    /// build cannot name.
    var title: String? {
        switch self {
        case .requested: AppBranding.Coaches.PackUpdate.requestedTitle
        case .approved: AppBranding.Coaches.PackUpdate.approvedTitle
        case .declined: AppBranding.Coaches.PackUpdate.declinedTitle
        case .cancelled: AppBranding.Coaches.PackUpdate.withdrawnTitle
        case .closed: AppBranding.Coaches.PackUpdate.closedTitle
        case .unknown: nil
        }
    }
}
