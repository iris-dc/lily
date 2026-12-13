import Foundation

/// A ready line of "Say hello": what someone says or asks a coach before a first session, whatever the sport. The
/// raw value names the line in identifiers and log lines, which never carry its words.
nonisolated enum HelloLine: String, CaseIterable, Identifiable, Sendable {
    case firstSession = "first-session"
    case whatToBring = "what-to-bring"
    case whereToMeet = "where-to-meet"

    var id: String { rawValue }

    /// The words that are sent, in the app's language.
    var text: String {
        switch self {
        case .firstSession: AppBranding.Coaches.RequestSent.firstSession
        case .whatToBring: AppBranding.Coaches.RequestSent.whatToBring
        case .whereToMeet: AppBranding.Coaches.RequestSent.whereToMeet
        }
    }
}

nonisolated extension String {
    /// The name a person of this display name is called by in a line that speaks to them: the first word, which
    /// is the first name where the name has one. A first word that ends in a period (an initial, a title) is no
    /// name to call someone by, so the whole name stands.
    var calledName: String {
        guard let first = split(whereSeparator: \.isWhitespace).first, first.last != "." else { return self }
        return String(first)
    }
}
