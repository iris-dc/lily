import Foundation

nonisolated extension AppBranding {
    /// Copy of reporting and blocking, plus the two legal documents' names (the Settings rows, the legal screens and
    /// the sign-up footnote share them).
    enum Moderation {
        /// The menu item on a profile and on an invite's card, and the report sheet's title for a person.
        static var reportPerson: String { localized("Report person") }
        static var block: String { localized("Block") }
        /// The confirmation before a block: "Block Marta?" over the line that says what a block does.
        static func blockConfirmationTitle(name: String) -> String { localized("Block \(name)?") }
        static var blockConfirmationMessage: String { localized("People you block disappear from your chats.") }
        static var reasonTitle: String { localized("Why are you reporting this?") }
        static var reasonSpam: String { localized("Spam") }
        static var reasonHarassment: String { localized("Harassment or hate") }
        static var reasonInappropriate: String { localized("Inappropriate content") }
        static var reasonOther: String { localized("Something else") }
        static var commentPlaceholder: String { localized("Anything else we should know? (optional)") }
        /// The bar button: one word, so the inline title beside it is not squeezed to "Report tourna…".
        static var send: String { Chat.send }
        static var thanks: String { localized("Thanks, we'll look into it") }
        /// Under `thanks` once a report went out.
        static var thanksMessage: String { localized("We review every report and act where the terms were broken.") }
        static var done: String { AppBranding.done }
        static var termsLink: String { localized("Terms of use") }
        static var privacyLink: String { localized("Privacy policy") }
    }
}
