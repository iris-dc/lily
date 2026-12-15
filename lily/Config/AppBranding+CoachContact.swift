import Foundation

/// Copy of where a coach works and what they hand out beyond the profile: the area and the venue, the meeting
/// point at the venue, and their page as a link and a QR code.
nonisolated extension AppBranding.Coaches {
    /// Where a coach works: the area every coach picks, the venue one may name, and what a page or a card says
    /// of a coach or a session without a venue.
    enum Place {
        /// The heading over the area on the coach profile page: the one part of a coach's place that is asked
        /// for, which the venue under it is not.
        static var areaTitle: String { localized("Area") }
        /// The area's search field.
        static var areaPlaceholder: String { localized("City, district or place") }
        static var venueTitle: String { localized("Venue") }
        static var venuePlaceholder: String { localized("Club, hall or court") }
        /// Under the venue's field: where the way there leads, true whether that spot is set yet or not.
        static var venueFooter: String { localized("Directions lead to the venue's spot on the map.") }
        /// Under the map's row while a venue is named over a spot that is an area's alone.
        static var venueSpotNotSet: String { localized("Set the venue's spot on the map") }
        static var venueTooLong: String {
            AppBranding.Forms.placeNameTooLong(limit: AppConfig.Coaches.locationNameMaxLength)
        }
        /// On the page of a coach without a venue, over the line that the place is to be agreed: roughly
        /// where, by the town the reader's device names their area with ("Around Gdańsk").
        static func around(_ locality: String) -> String { String(format: localized("Around %@"), locality) }
        /// What stands for a venue wherever there is none yet, in one wording on every screen: a coach's
        /// page, a request before it is sent and after, a session's card and its page.
        static var toBeAgreed: String { localized("Place to be agreed") }
    }

    /// Where exactly a coach meets people at their venue: the field on the coach's own screens, and the line
    /// under the venue on a coach's page and on a session's.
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
