import Foundation

/// Everything that identifies the product to the user. Change here, and every screen follows. Every line of copy is
/// read through `localized(_:)`, so it comes back in the app's language (`AppLocale`); the English text is the key.
nonisolated enum AppBranding {
    static let name = "iskra"

    /// One-word actions shared across features; a feature's own copy aliases them, so each is one key in the
    /// catalog whatever the sheet or panel.
    static var done: String { localized("Done") }
    static var remove: String { localized("Remove") }

    /// Copy shared by every event surface, so a preview card and a capacity bar can never disagree.
    enum Events {
        static var full: String { localized("Full") }
        /// The level row of the form and the filter sheet, and what an unknown level reads as.
        static var levelLabel: String { localized("Level") }
        static var anyLevel: String { localized("Any level") }

        /// The filter sheet on Explore, opened from the toolbar button.
        enum Filter {
            static var title: String { localized("Filters") }
            static var eventType: String { localized("Event type") }
            static var anyType: String { localized("Any type") }
            static var distance: String { localized("Distance from me") }
            /// Shown while the user's position is unknown: still pending, timed out or denied.
            static var locationUnavailable: String { localized("Distance needs your location") }
            static var attendees: String { localized("Attendees") }
            /// Its own key: "any" agrees with the attendee count in the gendered languages.
            static var anyAttendees: String { localized("Any (attendees)") }
            /// An attendee floor's chip: at least this many already in.
            static func atLeast(_ count: Int) -> String { localized("\(count)+") }
            static var timeOfDay: String { localized("Time of day") }
            /// Its own key: "any" agrees with the time in the gendered languages.
            static var anyTime: String { localized("Any (time)") }
            static var dates: String { localized("Specific dates") }
            static var from: String { localized("From") }
            static var until: String { localized("Until") }
            static var openSpotsOnly: String { localized("Open spots only") }
            /// Under the switch: what it hides.
            static var openSpotsFootnote: String { localized("Hides games that are already full") }
            static var reset: String { localized("Reset") }
            static var done: String { AppBranding.done }
            static var emptyTitle: String { localized("Nothing matches") }
            static var emptyMessage: String { localized("Try fewer filters, or show all events.") }
            static var showAll: String { localized("Show all events") }
            /// VoiceOver value of the toolbar button: whether any criterion is active.
            static var activeValue: String { localized("On") }
            static var inactiveValue: String { localized("Off") }
        }

        /// Optional event details on the detail screen. `free` is the model fallback in `SportEvent.priceText` and
        /// `Price.text`; cards and the detail screen check `isFree` first and never render it.
        static var free: String { localized("Free") }
        /// Leads a history row's caption: the game is over.
        static var ended: String { localized("Ended") }
        /// Leads a history row's caption while the game may still be going: all that is known is that it began.
        static var started: String { localized("Started") }
        /// The dot between caption parts. `EventCard` draws it as its own view; `captionSeparator` pads it for
        /// `Groups.caption`, the one joiner ("in 3 hours · 4 spots left · €5").
        static let separatorGlyph = "·"
        static let captionSeparator = " \(separatorGlyph) "
        /// Between the names of a short list inside one caption part ("Football, Tennis").
        static let listSeparator = ", "
        static var lookingForTitle: String { localized("Looking for") }
        /// The chip on the detail's map; tapping it hands the spot to Apple Maps.
        static var openInMaps: String { localized("Open in Maps") }

        static var loadFailedTitle: String { localized("Couldn't load events") }
        /// Heading over the Explore cards while the groups carousel sits above them.
        static var eventsSection: String { localized("Events") }
        static var loadFailedMessage: String { localized("Pull down to try again.") }

        /// The event form copy: the wizard's event pages and the edit sheet share it; `title` is the "+" menu's item.
        enum Create {
            /// VoiceOver label of the floating "+" that opens the creation wizard.
            static var menu: String { localized("Create") }
            static var title: String { localized("New event") }
            static var submit: String { localized("Create event") }
            static var gameSection: String { AppBranding.Events.event }
            static var titleField: String { localized("Title") }
            static var titlePlaceholder: String { localized("Event name") }
            static var eventType: String { Filter.eventType }
            static var startsAt: String { localized("When") }
            /// The optional finish time: the picker's label, the add affordance and the clear button's VoiceOver label.
            static var endsAt: String { localized("Finish time") }
            static var addEndsAt: String { localized("Add a finish time") }
            static var removeEndsAt: String { localized("Remove the finish time") }
            static var whereSection: String { localized("Where") }
            /// The Where footer while nothing is wrong, and the wizard's place caption: the round-5 rule, a chosen
            /// suggestion or a spot set on the map.
            static var whereHint: String { localized("Pick a suggested place or set the spot on the map.") }
            static var locationNamePlaceholder: String { localized("Place name") }
            /// The optional detail line under the address; the placeholder is its caption.
            static var locationDetailPlaceholder: String { localized("Apartment, floor or entrance") }
            /// The refusal when a typed place was never chosen: a suggestion must be tapped or the spot set; shared
            /// by the three kinds' messages.
            static var placeNotChosen: String { localized("Pick a suggested place or set the spot on the map") }
            static var pickOnMap: String { localized("Set the spot on the map") }
            /// The map row's label while nothing is chosen yet: the explicit alternative to picking a suggestion.
            static var orPickOnMap: String { localized("Or set the spot on the map") }
            /// Value of the map row while the draft has no coordinate yet.
            static var spotNotSet: String { localized("Not set") }
            /// Value of the map row once a spot is set; the exact coordinates stay on the picker screen.
            static var spotSet: String { localized("Spot set") }
            /// The wire's fallback location name when only a spot is given (`PlaceResolver`): `%f` latitude, `%f`
            /// longitude, four decimals (about 10 m). Never localized: a comma for the decimals would collide with
            /// the one between them.
            static let coordinateFormat = "%.4f, %.4f"
            static var mapTitle: String { localized("Where is it?") }
            static var mapHint: String { localized("Move the map until the pin sits on the spot.") }
            static var mapDone: String { AppBranding.done }
            /// Under the Game section of an edit once the game began, where the start is shown and not offered.
            static var startIsFixed: String { localized("The event has started, so its start can't change.") }
            static var playersSection: String { localized("Players") }
            static var detailsSection: String { localized("Details (optional)") }
            static var descriptionPlaceholder: String { localized("What to expect") }
            static var lookingForPlaceholder: String { localized("Who are you looking for?") }
            static var price: String { localized("Price per person") }
            static var pricePlaceholder: String { Events.free }
            /// The mock repository has no profile to read the host's name from; the backend stamps the real one.
            static var mockHostName: String { Groups.youSuffix }

            /// Stepper label: `count` is the capacity, the host included.
            static func capacity(_ count: Int) -> String {
                localized("\(count) players")
            }

            static func coordinateText(_ coordinate: Coordinate) -> String {
                String(format: coordinateFormat, coordinate.latitude, coordinate.longitude)
            }

            /// The price field's two hints, shared with a coach's offer.
            static var priceUnreadable: String { localized("Enter the price as a number") }
            static var priceOutOfRange: String { localized("Enter a price with at most two decimals") }

            /// The line under a field for one issue, naming the limit from `AppConfig.Events.Creation` where there is one.
            static func message(for issue: EventDraft.Issue) -> String {
                textMessage(for: issue) ?? valueMessage(for: issue)
            }

            /// The text fields: missing or over their length.
            private static func textMessage(for issue: EventDraft.Issue) -> String? {
                let limits = AppConfig.Events.Creation.self
                return switch issue {
                case .titleMissing: localized("Give the event a title")
                case .titleTooLong: localized("Keep the title under \(limits.titleMaxLength) characters")
                case .placeNotChosen: placeNotChosen
                case .locationNameTooLong: Forms.placeNameTooLong(limit: limits.locationNameMaxLength)
                case .descriptionTooLong: Forms.descriptionTooLong(limit: limits.descriptionMaxLength)
                case .lookingForTooLong: Forms.tooLong(limit: limits.lookingForMaxLength)
                default: nil
                }
            }

            /// When, where on the map, how many and how much.
            private static func valueMessage(for issue: EventDraft.Issue) -> String {
                let limits = AppConfig.Events.Creation.self
                return switch issue {
                case .startsAtTooSoon: Forms.startTooSoon(minutes: limits.minimumLeadTimeMinutes)
                case .endsBeforeStart: localized("Set the finish time after the start")
                case .endsTooFarBack: Forms.tooFarBack(hours: AppConfig.TimeWindow.pastHours)
                case .tooFarAhead: Forms.tooFarAhead(years: AppConfig.TimeWindow.futureYears)
                case .placeMissing: localized("Name the place or set the spot on the map")
                case .capacityOutOfRange:
                    localized("Between \(limits.capacityRange.lowerBound) and \(limits.capacityRange.upperBound) players")
                case .capacityBelowParticipants: localized("Keep at least as many spots as players who joined")
                case .priceUnreadable: priceUnreadable
                case .priceOutOfRange: priceOutOfRange
                default: ""
                }
            }
        }

        /// Segmented toolbar picker on Explore; the label is what VoiceOver reads for the control.
        static var presentationPicker: String { localized("View") }
        static var listPresentation: String { localized("List") }
        static var mapPresentation: String { localized("Map") }

        /// Open-spot counts for compact cards.
        static func spotsLeft(_ count: Int) -> String {
            localized("\(count) spots left")
        }

        /// Under the capacity bar, counting the way the bar fills: participants of capacity. The copy of a game that
        /// allows extras is in `AppBranding+Capacity.swift`.
        static func joined(_ count: Int, of capacity: Int) -> String {
            localized("\(count) of \(capacity) joined")
        }

        static func perPerson(_ priceText: String) -> String {
            localized("\(priceText) per person")
        }

        /// The finish time under the start on the facts card; `timeText` is already formatted for the locale.
        static func until(_ timeText: String) -> String {
            localized("Until \(timeText)")
        }

        static func level(_ levelName: String) -> String {
            localized("\(levelName) level")
        }
    }

    /// The landing's slides are `AppBranding.Intro`; under them the primary button and the glass "Sign in"
    /// (`signInAction`, which is also the email form's submit).
    static var landingPrimaryAction: String { localized("Explore events") }
    static var signInAction: String { localized("Sign in") }

    static var guestProfileTitle: String { localized("You're browsing as a guest") }
    static var guestProfileMessage: String { localized("Sign in to create events, join them and chat with players.") }

    static var signInSheetTitle: String { localized("Welcome back") }
    static var signInSheetSubtitle: String { localized("Sign in to create events, join and chat.") }

    /// Sign-in buttons: `providerName` is the provider's display name.
    static func signInButtonTitle(for providerName: String) -> String {
        localized("Continue with \(providerName)")
    }

    /// VoiceOver value of a provider button while its sign-in is in flight.
    static var signingInStatus: String { localized("Signing in") }
    static var dismissAction: String { localized("Dismiss") }
    static var signOutAction: String { localized("Sign out") }

    /// Email form inside the sign-in sheet. The sign-in title is `signInSheetTitle`, so sheet and form cannot drift.
    static var emailSignInSubtitle: String { localized("Use your email and a password.") }
    static var emailFieldPlaceholder: String { localized("Email") }
    static var passwordFieldPlaceholder: String { localized("Password") }
    /// What the eye in the password field does, read out in place of its glyph.
    static var showPasswordAction: String { localized("Show password") }
    static var hidePasswordAction: String { localized("Hide password") }
    static var signUpSheetTitle: String { localized("Create your account") }
    static var signUpAction: String { localized("Sign up") }
    static var signUpPrompt: String { localized("New here? Create an account") }
    /// The toggle under the sign-up form, one sentence so each language orders it its own way; `signUpPrompt` is its
    /// counterpart under the sign-in form.
    static var signInPrompt: String { localized("Already have an account? Sign in") }

    /// The agreement footnote under the sign-up form. The two document names are interpolated so each language
    /// orders the sentence its own way; the view swaps them in as tappable runs (`EmailSignInView.agreementText`).
    static func signUpAgreement(terms: String, privacy: String) -> String {
        localized("By creating an account you agree to the \(terms) and \(privacy).")
    }

    /// `minimumLength` is the minimum password length from `AppConfig.Auth`.
    static func passwordHint(minimumLength: Int) -> String {
        localized("At least \(minimumLength) characters")
    }

    /// The rule's line for a password the pool would refuse for something other than being short.
    static var passwordEdgeSpaceHint: String { localized("No spaces at the start or end") }
    static func passwordTooLongHint(maximumLength: Int) -> String {
        localized("At most \(maximumLength) characters")
    }

    /// Confirmation step of the email form, after a sign-up (or a sign-in refused as unconfirmed).
    static var confirmEmailTitle: String { localized("Check your email") }
    /// What the code's field is called to VoiceOver; its boxes carry no placeholder.
    static var confirmationCodeLabel: String { localized("Confirmation code") }
    static var confirmAction: String { localized("Confirm") }
    static var resendCodeAction: String { localized("Resend code") }
    /// The same action while the last mail is a moment old, with the seconds until it is free again.
    static func resendCodeAction(inSeconds seconds: Int) -> String {
        localized("Resend code in \(seconds)s")
    }
    static var backToSignInAction: String { localized("Back to sign in") }

    static func confirmEmailSubtitle(email: String) -> String {
        localized("We sent a code to \(email)")
    }

    /// Tab titles double as navigation titles.
    static var homeTitle: String { localized("Home") }
    static var exploreTitle: String { localized("Explore") }
    static var profileTitle: String { localized("Profile") }

    static var exploreEmptyTitle: String { localized("Nothing yet") }
    static var exploreEmptyMessage: String { localized("New events show up here as people create them.") }

    /// The Home tab's guest, empty and failure copy; the segments' copy is in `AppBranding+HomeSegments.swift`.
    enum Home {
        static var noGames: String { localized("Events you join or host will appear here.") }
        static var guestMessage: String { localized("Sign in to see your groups and the events you join or host.") }
        static var groupsLoadFailed: String { localized("Couldn't load your groups. Pull down to try again.") }
        static var gamesLoadFailed: String { localized("Couldn't load your events. Pull down to try again.") }
    }

    /// Event detail.
    static var joinAction: String { localized("Join") }
    static var leaveAction: String { localized("Leave") }
    static var eventFullAction: String { localized("Event is full") }
    static var hostingNotice: String { localized("You host this event") }
}
