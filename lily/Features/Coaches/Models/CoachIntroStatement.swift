import Foundation

/// What the become-a-coach flow says before it asks anything: four plain statements, each a mark, a title and a
/// line, in the order the flow's pages then follow.
nonisolated enum CoachIntroStatement: CaseIterable, Hashable, Sendable {
    case offer
    case hours
    case approve
    case chat

    private typealias Copy = AppBranding.Coaches.Become

    var symbolName: String {
        switch self {
        case .offer: DesignTokens.Symbols.coachOffers
        case .hours: DesignTokens.Symbols.game
        case .approve: DesignTokens.Symbols.coachApproves
        case .chat: DesignTokens.Symbols.chat
        }
    }

    var title: String {
        switch self {
        case .offer: Copy.introOfferTitle
        case .hours: Copy.introHoursTitle
        case .approve: Copy.introApproveTitle
        case .chat: Copy.introChatTitle
        }
    }

    var message: String {
        switch self {
        case .offer: Copy.introOfferMessage
        case .hours: Copy.introHoursMessage
        case .approve: Copy.introApproveMessage
        case .chat: Copy.introChatMessage
        }
    }
}
