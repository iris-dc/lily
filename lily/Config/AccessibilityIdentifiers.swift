import Foundation

/// Accessibility identifiers the app puts on controls for the UI tests to query. A UI test that reads one mirrors the
/// literal by hand (as it does for `AppConfig.LaunchArguments`), so a rename here must be repeated there or the test
/// stops finding the control.
nonisolated enum AccessibilityIdentifiers {
    /// Segmented list/map picker in the Explore toolbar.
    static let eventsPresentation = "events-presentation"
    /// Toolbar button that opens the filter sheet.
    static let eventsFilter = "events-filter"
    /// The "Any type" chip in the filter sheet; the per-type chips come from `filterType(_:)`.
    static let filterTypeAny = "filter-type-any"
    /// The filter's type search field and its "See all" expander chip.
    static let filterTypeSearch = "filter-type-search"
    static let filterTypeExpand = "filter-type-expand"
    /// The distance slider in the filter sheet.
    static let filterDistance = "filter-distance"
    /// The attendee-floor chips in the filter sheet: "Any", then one per offered floor.
    static let filterAttendeesAny = "filter-attendees-any"
    /// The time-of-day chips in the filter sheet: "Any", then one per part of the day.
    static let filterTimeAny = "filter-time-any"
    /// The section that says a filter is on, above Explore's list, over its map and above Find's list: its words,
    /// a button that opens the filter, and its Reset.
    static let activeFilter = "active-filter"
    static let activeFilterOpen = "active-filter-open"
    static let activeFilterReset = "active-filter-reset"
    static let eventsMap = "events-map"
    /// The invisible stand-in where content is still on its way (`LoadingSpace`).
    static let loadingSpace = "loading-space"
    /// The panel the map pulls up for the selected pin, its grabber and close button, the link to the event's page
    /// and its actions.
    static let mapSelectedCard = "map-selected-card"
    static let mapPanelGrabber = "map-panel-grabber"
    static let mapPanelClose = "map-panel-close"
    static let mapPanelPage = "map-panel-page"
    static let mapPanelPrimary = "map-panel-primary"
    static let mapPanelDirections = "map-panel-directions"
    static let mapPanelInvite = "map-panel-invite"
    /// The floating "+" on Explore: one tap opening the creation wizard (a guest gets the sign-in sheet).
    static let eventsCreate = "events-create"
    /// Fields and actions of the create sheet.
    static let createTitle = "create-title"
    static let createLocationName = "create-location-name"
    /// The optional detail line under the address (apartment, floor, entrance).
    static let createLocationDetail = "create-location-detail"
    static let createPickOnMap = "create-pick-on-map"
    /// The optional finish time: the add affordance, the picker and its clear button.
    static let createEndsAtAdd = "create-ends-at-add"
    static let createEndsAt = "create-ends-at"
    static let createFixedStart = "create-fixed-start"
    static let createEndsAtRemove = "create-ends-at-remove"

    /// One place suggestion under the create form's name field, by its position.
    static func createPlaceSuggestion(_ index: Int) -> String {
        "create-place-suggestion-\(index)"
    }
    static let createMap = "create-map"
    static let createMapDone = "create-map-done"
    static let createCapacity = "create-capacity"
    static let createPlayerLimit = "create-player-limit"
    static let createPrice = "create-price"
    static let createSubmit = "create-submit"
    static let createCancel = "create-cancel"
    /// The event detail's toolbar menu, shown to the host, and its Edit item; the sheet reuses the create identifiers.
    static let eventMore = "event-more"
    static let eventEdit = "event-edit"
    /// The non-interactive map on the event detail.
    static let eventDetailMap = "event-detail-map"
    /// The group card under an event's facts, pushing the group when it is public and live.
    static let eventHostedGroup = "event-hosted-group"
    /// The in-body action row under the event's facts, mirroring the tournament's.
    static let eventActionChat = "event-action-chat"
    static let eventActionInvite = "event-action-invite"

    /// The edit form's compact type picker: its search field, its "See all" expander and one chip per offered type
    /// ("draft-type-football").
    static let draftTypeSearch = "draft-type-search"
    static let draftTypeExpand = "draft-type-expand"
    static func draftType(_ type: EventType) -> String {
        "draft-type-\(type.wireName)"
    }

    /// Fields and actions of the email form in the sign-in sheet. The toggle switches sign in / sign up and, on the
    /// confirmation step, reads "Back to sign in".
    static let authEmail = "auth-email"
    /// The password's field, the text drawn over it while the eye shows the password, and the eye.
    static let authPassword = "auth-password"
    static let authPasswordShown = "auth-password-shown"
    static let authPasswordReveal = "auth-password-reveal"
    static let authConfirmationCode = "auth-confirmation-code"
    static let authSubmit = "auth-submit"
    static let authModeToggle = "auth-mode-toggle"
    static let authResendCode = "auth-resend-code"
    /// "Forgot password?" on the sign-in step; the reset's own step reuses the code, password and submit identifiers.
    static let authForgotPassword = "auth-forgot-password"
    /// The reset step's footnote on a code that does not come.
    static let authCodeHelp = "auth-code-help"
    static let signInClose = "sign-in-close"
    static let authBack = "auth-back"
    /// The agreement footnote under the sign-up form; its two link runs push the in-app legal screens.
    static let authAgreement = "auth-agreement"

    /// One chip per event type in the filter sheet, e.g. `filter-type-football`.
    static func filterType(_ type: EventType) -> String {
        "filter-type-\(type.wireName)"
    }

    /// One chip per offered attendee floor, e.g. `filter-attendees-5`.
    static func filterAttendees(_ floor: Int) -> String {
        "filter-attendees-\(floor)"
    }

    /// One chip per part of the day, e.g. `filter-time-morning`.
    static func filterTime(_ time: TimeOfDay) -> String {
        "filter-time-\(time.rawValue)"
    }

    /// The shared error popup's words where they scroll: a message too long for the room it has.
    static let errorPopupScroll = "error-popup-scroll"
}
