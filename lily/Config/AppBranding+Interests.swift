import Foundation

nonisolated extension AppBranding {
    /// Copy of the interests: the page an account sees once, the card on Profile and the sheet that edits them.
    enum Interests {
        /// The page's headline.
        static var question: String { localized("What are you into?") }
        static var caption: String {
            localized("Pick a few. The events, groups and tournaments you care about come first.")
        }
        static var skip: String { localized("Skip") }
        static var proceed: String { localized("Continue") }

        /// The card on Profile and the editor's title.
        static var title: String { localized("Interests") }
        /// The card's line while nothing is chosen: a nudge to choose.
        static var emptySubtitle: String { localized("Pick the sports you are into") }
        /// Under the editor's picker: what the choice is for.
        static var footer: String { localized("Events, groups and tournaments of these sports come first.") }
        static var save: String { Events.Edit.save }

        /// The card's line: the sports by name, in the order given (the backend's, which is the picker's).
        static func summary(of interests: [EventType]) -> String {
            interests.map(\.displayName).formatted(.list(type: .and, width: .narrow).locale(AppLocale.locale))
        }
    }
}
