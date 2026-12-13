import Foundation

nonisolated extension AppBranding.Coaches {
    /// Session packs on the coach's own side: an offer's packs in its editor and in the list of the coach's
    /// offers, the requests for a pack under the Coaching pane's "To answer", and the packs clients hold with the
    /// coach. What both sides of a pack say in the same words is the player's side's copy (`PlayerPacks`): a
    /// pack's terms, what it saves and what it has left.
    enum CoachPacks {
        static var title: String { localized("Packs") }
        /// Under the heading in an offer's editor.
        static var caption: String {
            localized("Several sessions at one price. People ask for a pack, and you approve each request.")
        }
        static var add: String { localized("Add pack") }
        static var remove: String { localized("Remove pack") }
        /// Beside the price field of a pack's row, and what the field reads aloud.
        static var price: String { localized("Price for the pack") }
        /// Under the rows once the list is full, and the list's issue when it holds more.
        static var limit: String { localized("That is as many packs as an offer can list.") }
        /// "5 sessions": how many a pack holds, beside the stepper of its row in the editor.
        static func sessions(_ count: Int) -> String { AppBranding.Coaches.Dashboard.sessions(count) }

        /// Under the name on a request's card, where a session's request says who the client is.
        static var asksForPack: String { localized("Asks for a pack") }
        static var declineTitle: String { localized("Decline this pack request?") }
        /// Under the decline's confirmation: what the other side learns.
        static var declineMessage: String { localized("The person is told, and no session is booked from the pack.") }
        /// "4 of 5 left": what an approved pack still holds.
        static func left(_ remaining: Int, of sessions: Int) -> String {
            AppBranding.Coaches.PlayerPacks.left(remaining, of: sessions)
        }
        /// A pack's quiet action on the pane, and the confirmation's own.
        static var close: String { AppBranding.Coaches.PlayerPacks.closePack }
        static var closeTitle: String { AppBranding.Coaches.PlayerPacks.closeTitle }
        /// Under the close's confirmation: what closing means, as the coach reads it.
        static var closeMessage: String {
            localized("No further session can be booked from it. The sessions already booked stay as they are.")
        }
        static var keepPack: String { AppBranding.Coaches.PlayerPacks.keepPack }

        /// The line under a pack's row, or under the list, for one issue, naming the limit from `AppConfig.Coaches`
        /// where there is one.
        static func message(for issue: OfferPackDraft.Issue) -> String {
            let range = AppConfig.Coaches.packSessionsRange
            return switch issue {
            case .tooManyPacks: limit
            case .offerIsFree: localized("Only an offer with a price has packs. Set a price, or remove the packs.")
            case .sessionsOutOfRange: sessionsOutOfRange(from: range.lowerBound, to: range.upperBound)
            case .sessionsRepeated: localized("Another pack of this offer holds as many sessions")
            case .priceMissing: localized("Enter the pack's price")
            case .priceUnreadable: AppBranding.Events.Create.priceUnreadable
            case .priceOutOfRange: AppBranding.Events.Create.priceOutOfRange
            case .priceAboveSessions: localized("A pack costs no more than its sessions one by one")
            }
        }

        private static func sessionsOutOfRange(from lowest: Int, to highest: Int) -> String {
            localized("A pack holds between \(lowest) and \(highest) sessions")
        }
    }
}
