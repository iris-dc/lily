import Foundation

/// Copy of the coach's own side: becoming a coach, the offers and the general hours, the Coaching dashboard, the
/// schedule with its week grid and the coach profile.
nonisolated extension AppBranding.Coaches {
    static var coachingSegment: String { localized("Coaching") }

    /// The paged flow behind "Coach on iskra": a title and a caption per step, the fields, and each issue's hint.
    enum Become {
        static var sportsTitle: String { localized("What do you coach?") }
        static var sportsCaption: String { localized("Pick up to three sports. People find you by them.") }
        static var aboutTitle: String { AppBranding.About.title }
        static var aboutCaption: String {
            localized("Your name, a headline for your card, and a few lines on how you coach.")
        }
        static var headlinePlaceholder: String { localized("Headline") }
        static var aboutPlaceholder: String { localized("A few lines about how you coach") }
        static var offersTitle: String { localized("What do you offer?") }
        static var offersCaption: String {
            localized("Each offer is a session people can book: a name, a length and a price.")
        }
        static var placeTitle: String { localized("Where do you coach?") }
        static var placeCaption: String { localized("The court, hall or park people come to.") }
        static var hoursTitle: String { localized("When do you coach?") }
        static var hoursCaption: String {
            localized("Your general hours repeat every week. Single days are changed in your schedule later.")
        }
        static var submit: String { localized("Start coaching") }

        /// The line under a step's fields for one issue, naming the limit from `AppConfig.Coaches` where there is one.
        static func message(for issue: CoachDraft.Issue) -> String {
            listMessage(for: issue) ?? nameMessage(for: issue) ?? fieldMessage(for: issue)
        }

        /// The name the coach is listed under, worded and limited as the profile's own editor has it.
        private static func nameMessage(for issue: CoachDraft.Issue) -> String? {
            switch issue {
            case .nameMissing: localized("Enter your name")
            case .nameIsPlaceholder: AppBranding.DisplayName.defaultSubtitle
            case .nameTooLong: AppBranding.DisplayName.tooLong(limit: AppConfig.DisplayName.length.upperBound)
            default: nil
            }
        }

        /// The offers and the weekly rules: what is missing from a list, or wrong with one of its rows.
        private static func listMessage(for issue: CoachDraft.Issue) -> String? {
            switch issue {
            case .offersMissing: localized("Add at least one offer")
            case .tooManyOffers: Offers.limit
            case .offerNameMissing: Offers.message(for: .nameMissing)
            case .offerNameTooLong: Offers.message(for: .nameTooLong)
            case .offerLengthInvalid: localized("Set each offer's length again")
            case .hoursInvalid: Hours.message(for: .endNotAfterStart)
            case .tooManyHoursRules: Hours.limit
            default: nil
            }
        }

        /// The sports, the texts and the place.
        private static func fieldMessage(for issue: CoachDraft.Issue) -> String {
            let limits = AppConfig.Coaches.self
            return switch issue {
            case .typesMissing: localized("Pick at least one sport")
            case .tooManyTypes: sportsCaption
            case .headlineMissing: localized("Write a headline for your card")
            case .headlineTooLong: AppBranding.Forms.tooLong(limit: limits.headlineLength.upperBound)
            case .aboutTooLong: AppBranding.Forms.descriptionTooLong(limit: limits.aboutMaxLength)
            case .placeNameMissing: AppBranding.Forms.placeNameMissing
            case .placeNameTooLong: AppBranding.Forms.placeNameTooLong(limit: limits.locationNameMaxLength)
            case .coordinateMissing: AppBranding.Events.Create.pickOnMap
            case .placeNotChosen: AppBranding.Events.Create.placeNotChosen
            default: ""
            }
        }
    }

    /// The list of a coach's offers and the page that adds or edits one.
    enum Offers {
        static var title: String { localized("Offers") }
        static var add: String { localized("Add offer") }
        static var newTitle: String { localized("New offer") }
        static var editTitle: String { localized("Offer") }
        static var namePlaceholder: String { AppBranding.Groups.Create.nameField }
        static var length: String { localized("Length") }
        static var price: String { localized("Price") }
        static var delete: String { localized("Delete offer") }
        /// Under the list once it is full.
        static var limit: String { localized("That is as many offers as a coach can list.") }
        /// Where the delete would stand on a coach's only offer.
        static var lastOffer: String { localized("A coach lists at least one offer.") }

        static func message(for issue: CoachOfferDraft.Issue) -> String {
            switch issue {
            case .nameMissing: localized("Give the offer a name")
            case .nameTooLong: AppBranding.Forms.nameTooLong(limit: AppConfig.Coaches.offerNameLength.upperBound)
            case .priceUnreadable: AppBranding.Events.Create.priceUnreadable
            case .priceOutOfRange: AppBranding.Events.Create.priceOutOfRange
            }
        }
    }

    /// General availability: the weekly rules and the page that adds or edits one.
    enum Hours {
        static var title: String { localized("General availability") }
        static var caption: String { localized("These hours repeat every week.") }
        static var add: String { localized("Add hours") }
        /// What a gap's mark on the coach's grid does, for VoiceOver: "Show 06:00 – 16:00".
        static func showHours(_ hours: String) -> String { String(format: localized("Show %@"), hours) }
        static var newTitle: String { localized("New hours") }
        static var editTitle: String { localized("Hours") }
        static var days: String { localized("Days") }
        /// Their own keys: a time of day, where the filter's "From" and "Until" speak of dates.
        static var from: String { localized("From (time)") }
        static var to: String { localized("To (time)") }
        static var delete: String { localized("Delete hours") }
        static var none: String { localized("No general hours yet. You can still open single days in your schedule.") }
        /// Under the list once it is full.
        static var limit: String { localized("That is as many sets of hours as a coach can keep.") }
        /// Between the two ends of a run of days or of hours ("Mon – Fri", "08:00 – 17:00"); the ends are the
        /// system's wording. The spaces do not break, so a range never ends a line on its dash.
        static let rangeSeparator = "\u{00A0}–\u{00A0}"
        /// Between the runs of days a rule names ("Mon – Wed, Sat").
        static let listSeparator = AppBranding.Events.listSeparator

        static func message(for issue: HoursRuleDraft.Issue) -> String {
            switch issue {
            case .daysMissing: localized("Pick at least one day")
            case .endNotAfterStart: localized("Set the end after the start")
            }
        }
    }

    /// The Coaching pane: the requests to answer, the confirmed sessions, the stats line and the link rows.
    enum Dashboard {
        static var requests: String { localized("Requests") }
        static func requests(_ count: Int) -> String { localized("Requests (\(count))") }
        static var noRequestsTitle: String { localized("No requests right now") }
        static var noRequestsMessage: String { localized("When someone asks for a session, it shows up here.") }
        static var newClient: String { localized("New client") }
        /// "3rd session with you": the number arrives worded (an ordinal in English, the plain number elsewhere).
        static func sessionWithYou(_ number: String) -> String { localized("\(number) session with you") }
        /// A note as the card quotes it, in the language's own quotation marks.
        static func quoted(_ note: String) -> String { localized("“\(note)”") }
        static func asked(_ when: String) -> String { localized("Asked \(when)") }
        static var approve: String { localized("Approve") }
        static var decline: String { AppBranding.Inbox.decline }
        static var declineTitle: String { localized("Decline this request?") }
        static var keepRequest: String { localized("Keep request") }
        /// Under both confirmations, the decline's and the cancel's: what the other side learns.
        static var answerMessage: String { localized("The person is told, and the time becomes free again.") }
        static var thisWeek: String { localized("This week") }
        static var later: String { localized("Later (sessions)") }
        static func sessionsThisWeek(_ count: Int) -> String { localized("\(count) sessions this week") }
        static var schedule: String { AppBranding.Create.tournamentSchedule }
        static var scheduleSubtitle: String { localized("General hours and single days") }
        static var offersSubtitle: String { localized("What people can book") }
        static var profile: String { localized("Coach profile") }
        static var profileSubtitle: String { localized("Sports, about you, place, visibility") }
        /// Beside the stats while the coach is off the list.
        static var paused: String { localized("Paused: you are not in the coaches list") }
    }

    /// The coach's schedule page: the week grid of their own hours.
    enum ScheduleEditor {
        static var weekTitle: String { localized("Single days") }
        static var weekCaption: String {
            localized("Tap a half hour to open or close it on that date. A dot marks a changed day: tap its date to reset it.")
        }
        /// Their own keys: hours that are open or closed, not a thing that opens.
        static var open: String { localized("Open (hours)") }
        static var closed: String { localized("Closed (hours)") }
        static var booked: String { localized("Booked") }
        static var requested: String { localized("Requested") }
        /// The mark on a date whose hours are its own.
        static var changedDay: String { localized("Changed day") }
        static var resetDay: String { localized("Reset day") }
        static var bookingsFootnote: String {
            localized("Changes never touch sessions that are already requested or confirmed.")
        }
        static var tooManyStretches: String {
            localized("That day cannot be split into more stretches of hours. Reset the day to start over.")
        }
    }

    /// The coach profile page: what people read about the coach, and whether they are listed.
    enum Profile {
        static var sports: String { localized("Sports") }
        static var place: String { AppBranding.Create.eventPlace }
        static var listed: String { localized("Show me in the coaches list") }
        static var listedFootnote: String {
            localized("While this is off nobody new can find or book you. Sessions already agreed stay.")
        }
        static var viewPage: String { localized("View my page") }
    }
}
