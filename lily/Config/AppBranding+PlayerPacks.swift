import Foundation

/// Copy of session packs as the person who books meets them: an offer's packs on a coach's page, the sheet that
/// asks for one, "My packs" on My sessions, a session booked from a pack, and the line of a session taken from one.
nonisolated extension AppBranding.Coaches {
    enum PlayerPacks {
        /// A pack by its size, on a coach's page.
        static func packOf(_ sessions: Int) -> String { localized("Pack of \(sessions)") }
        /// What a pack saves against its sessions one by one, after its price on either side's screens; the
        /// percent arrives worded.
        static func saving(_ percent: String) -> String { localized("save \(percent)") }
        /// The sheet's title, and what a pack's row on a coach's page leads to.
        static var getPack: String { localized("Get a pack") }

        /// A pack's terms, wherever either side reads them (`OfferPack.termsLine`); the price arrives worded.
        static func sessionsFor(_ sessions: Int, price: String) -> String { localized("\(sessions) sessions for \(price)") }
        /// The sheet: what the pack saves, and the three things to know before asking.
        static func savingLine(_ percent: String) -> String { localized("\(percent) less than booking them one by one") }
        static func approval(_ coach: String) -> String { localized("\(coach) approves each pack.") }
        static var payment: String { localized("You pay the coach directly. The app takes no payment.") }
        static var goesBack: String { localized("A session cancelled before its start goes back into the pack.") }
        static var submit: String { localized("Ask for this pack") }
        /// What the sheet says in "Request sent"'s place when the pack asked for turns out to be the
        /// caller's already: nothing was asked.
        static var alreadyYours: String { localized("You already have this pack") }

        /// "My packs" on My sessions.
        static var sectionTitle: String { localized("My packs") }
        /// How many of a pack's sessions are still to book; the pack's size arrives worded.
        static func left(_ remaining: Int, of sessions: Int) -> String {
            let size = sessions.formatted(.number.locale(AppLocale.locale))
            return localized("\(remaining) of \(size) left")
        }
        /// A pack whose every session is taken, in the words its refusal has.
        static var noneLeft: String { localized("No sessions left") }
        static var closeTitle: String { localized("Close this pack?") }
        static var closeMessage: String {
            localized("No more sessions can be booked from it. The sessions you have booked stay, and the coach is told.")
        }
        /// The card's quiet action and the question's yes: worded with the pack, so neither reads as closing
        /// the screen.
        static var closePack: String { localized("Close pack") }
        static var keepPack: String { localized("Keep pack") }
        /// A request the coach has not answered: whose answer is awaited, and the way to take it back.
        static func waiting(for coach: String) -> String { AppBranding.Coaches.NewTime.waiting(for: coach) }
        static var withdraw: String { AppBranding.Coaches.NewTime.withdraw }
        static var withdrawTitle: String { localized("Withdraw this request?") }
        /// No "any time": only so many requests may wait at once, and be made in a day.
        static var withdrawMessage: String {
            localized("The coach has not answered it yet. You can ask for a pack again, within the day's limit of requests.")
        }
        static var keepRequest: String { AppBranding.Coaches.Dashboard.keepRequest }

        /// A session booked from a pack: what the schedule's bar says under the chosen session and what stands
        /// in the price's place on the request, in the same words, and the switch back to the price.
        static func fromYourPack(left remaining: Int) -> String { localized("From your pack · \(remaining) left") }
        static var paySingly: String { localized("Pay for this one instead") }

        /// A session taken from a pack, where its price would stand: to the person who booked it, and to its
        /// coach.
        static func sessionLine(packOf sessions: Int, for reader: BookingRole) -> String {
            reader == .coach ? localized("From a pack of \(sessions)") : localized("From your pack of \(sessions)")
        }
    }
}
