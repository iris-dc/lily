import Foundation

/// Copy of what a coach hands out beyond the profile: the meeting point at their place, and their page as a link
/// and a QR code.
nonisolated extension AppBranding.Coaches {
    /// Where exactly a coach meets people at their place: the field on the coach's own screens, and the line
    /// under the place on a coach's page and on a session's.
    enum MeetingPoint {
        static var title: String { localized("Meeting point") }
        static var placeholder: String { localized("Clubhouse door, court 3") }
        static var footer: String { localized("It shows on your coach page and on every confirmed session.") }
        static var tooLong: String { AppBranding.Forms.tooLong(limit: AppConfig.Coaches.meetingPointLimit) }
        /// What VoiceOver reads for the line under a place, whose glyph alone says what it is.
        static func spoken(_ point: String) -> String { localized("Meeting point: \(point)") }
    }

    /// A coach's page passed on: the chip, the row at the flow's end, the page's own action and the sheet with
    /// the QR code.
    enum Share {
        static var action: String { AppBranding.Chat.Attachments.share }
        /// The sheet's title and the row at the flow's end.
        static var title: String { localized("Share your coach page") }
        static var subtitle: String { localized("A link for your club, your clients, your bio") }
        /// Under the QR code.
        static var scanHint: String { localized("Scan the code to open your page in iskra.") }
        /// What VoiceOver says the QR code is.
        static var codeLabel: String { localized("QR code of your coach page") }
        static var copy: String { AppBranding.GroupChats.InviteLink.copy }
        static var copied: String { AppBranding.GroupChats.InviteLink.copied }
    }
}
