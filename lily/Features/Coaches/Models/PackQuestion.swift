import Foundation

/// What "My packs" asks before it writes: whether an approved pack is closed, or a request taken back.
nonisolated enum PackQuestion: Identifiable, Hashable, Sendable {
    case close(SessionPack)
    case withdraw(SessionPack)

    var pack: SessionPack {
        switch self {
        case .close(let pack), .withdraw(let pack): pack
        }
    }

    var id: String { pack.id }
}

/// The question in words: what is asked, what a yes means, and the two answers.
nonisolated extension PackQuestion {
    private typealias Copy = AppBranding.Coaches.PlayerPacks

    var title: String {
        switch self {
        case .close: Copy.closeTitle
        case .withdraw: Copy.withdrawTitle
        }
    }

    var message: String {
        switch self {
        case .close: Copy.closeMessage
        case .withdraw: Copy.withdrawMessage
        }
    }

    /// The answer that writes.
    var confirmTitle: String {
        switch self {
        case .close: Copy.closePack
        case .withdraw: Copy.withdraw
        }
    }

    /// The answer that leaves the pack as it is.
    var keepTitle: String {
        switch self {
        case .close: Copy.keepPack
        case .withdraw: Copy.keepRequest
        }
    }
}
