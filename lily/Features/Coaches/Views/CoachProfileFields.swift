import SwiftUI

/// Where a coach's fields stand, which decides the leading edge of the words outside them (a field's caption,
/// its marker, its line, a hint): on a step of the flow they share the fields' own edge, as the step's title and
/// caption do; on the coach profile page, a detail page, they stand in from it as that page's headings do, so
/// either page has one edge for its words.
enum CoachFieldsEdge {
    case flowStep
    case detailPage

    /// How far the words stand in from the fields' edge: a detail section's own inset, or nothing.
    var inset: CGFloat { self == .detailPage ? DesignTokens.Spacing.xs : 0 }
}

/// The name the coach is listed under, the headline of their card and the text about them, shared by the wizard's
/// step and the coach profile page; the caller owns the focus, since a wizard step scrolls its focused field into
/// view. The name is the account's display name, typed as on the profile's own page, with that page's line under
/// it: where the name shows, or what is wrong with it. That line stands right under the field because the
/// page's own hint, under its last field, is behind the keyboard while the name is typed.
struct CoachAboutFields: View {
    enum Field: Hashable {
        case name
        case headline
        case about
    }

    @Binding var draft: CoachDraft
    let focus: FocusState<Field?>.Binding
    var edge = CoachFieldsEdge.flowStep

    private typealias Copy = AppBranding.Coaches.Become

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            TextField(AppBranding.DisplayName.placeholder, text: $draft.displayName)
                .textInputAutocapitalization(.words)
                .textContentType(.name)
                .autocorrectionDisabled()
                .focused(focus, equals: .name)
                .submitLabel(.done)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachName)
                .lilyField()
                .id(Field.name)
            CoachFieldFootnote(text: AppBranding.DisplayName.footer, issue: draft.nameIssues.first.map(Copy.message(for:)))
                .padding(.horizontal, edge.inset)
        }
        TextField(Copy.headlinePlaceholder, text: $draft.headline)
            .textInputAutocapitalization(.sentences)
            .focused(focus, equals: .headline)
            .submitLabel(.done)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachHeadline)
            .lilyField()
            .id(Field.headline)
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            TextField(Copy.aboutPlaceholder, text: $draft.about, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(DesignTokens.Layout.multilineFieldLines)
                .focused(focus, equals: .about)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachAbout)
                .lilyMultilineField()
                .id(Field.about)
            OptionalMarker()
                .padding(.horizontal, edge.inset)
        }
    }
}

/// The area the coach works in, picked as an event's place is: the search field with the geocoder's suggestions
/// in one card right under it, then the caller's pick-on-map row (the wizard pushes its own path element, the
/// profile page its own destination). A tapped suggestion is the area, and names the venue too when the place is
/// one. What the chosen spot's surroundings are called is asked once per chosen spot, for the row's label
/// (`PlaceMapRowLabel`) and for the field, which reads the area's name once the area is chosen and again once
/// a search in it is over, so it never stands empty over an area that is set. Under the row, while a venue is
/// named over a spot that is an area's alone, stands the line that asks for the venue's own spot: the row above
/// it is where that is set.
struct CoachPlaceFields<MapRow: View>: View {
    private enum Focus: Hashable {
        case search
    }

    @Bindable var editor: CoachProfileEditor
    var edge = CoachFieldsEdge.flowStep
    @ViewBuilder let mapRow: () -> MapRow
    /// The geocoder's places for the typed name, filled by `PlaceNameField`'s debounced machinery.
    @State private var suggestions: [PlaceSuggestion] = []
    @FocusState private var focus: Focus?

    var body: some View {
        PlaceNameField(name: $editor.draft.area.locationName,
                       placeholder: AppBranding.Coaches.Place.areaPlaceholder,
                       identifier: AccessibilityIdentifiers.coachPlaceName,
                       focus: $focus,
                       equals: .search,
                       suggestions: $suggestions,
                       query: { editor.areaSearchQuery },
                       search: { await editor.placeSuggestions(for: $0) })
            .lilyField()
            .onChange(of: focus) {
                if focus == nil { editor.settleAreaSearch() }
            }
        if !suggestions.isEmpty {
            GlassCard {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    PlaceSuggestionRows(suggestions: suggestions) { suggestion in
                        editor.draft.pickArea(suggestion)
                        suggestions = []
                    }
                }
            }
        }
        mapRow()
            .task(id: editor.areaToName) { await editor.nameArea() }
        WizardIssueHint(message: editor.draft.venueSpotIssues.first.map(AppBranding.Coaches.Become.message(for:)))
            .padding(.horizontal, edge.inset)
    }
}

extension PlaceMapRowLabel {
    /// The area's pick-on-map row as `editor`'s draft stands: the way to the map over the area the coach chose,
    /// by the name the device has for its surroundings, or that a spot is set while it has none.
    init(editor: CoachProfileEditor) {
        self.init(placeChosen: editor.draft.area.isChosen,
                  hasSpot: editor.draft.coordinate != nil,
                  namesSpot: true,
                  spotName: editor.areaName,
                  isSetOnMap: editor.draft.area.spotPickedOnMap)
    }
}

/// The venue a coach may name and, once one is named, where exactly they meet people there ("Clubhouse door,
/// court 3"). Both may stay empty: a coach without a venue agrees a place with each client, and a meeting point
/// is not offered without a venue. Each field stands under its name, marked optional, with its line right
/// under it: what it is for, or, once it is too long, how long it may be; the page's own hint leaves both out.
/// The caller owns the focus, since a wizard step scrolls its focused field into view.
struct CoachVenueFields: View {
    enum Field: Hashable {
        case venue
        case meetingPoint
    }

    @Binding var draft: CoachDraft
    let focus: FocusState<Field?>.Binding
    var edge = CoachFieldsEdge.flowStep

    private typealias Copy = AppBranding.Coaches.Place
    private typealias Point = AppBranding.Coaches.MeetingPoint

    var body: some View {
        row(for: .venue,
            text: $draft.venueName,
            footnote: CoachFieldFootnote(text: Copy.venueFooter, issue: draft.venueIssues.isEmpty ? nil : Copy.venueTooLong))
        if draft.trimmedVenueName != nil {
            row(for: .meetingPoint,
                text: $draft.meetingPoint,
                footnote: CoachFieldFootnote(text: Point.footer, issue: draft.meetingPointIssues.isEmpty ? nil : Point.tooLong))
        }
    }

    /// One optional line of text under its name, with its line under it. What a page scrolls to while the field
    /// has the keyboard is the field's own case.
    private func row(for field: Field, text: Binding<String>, footnote: CoachFieldFootnote) -> some View {
        captioned(field.title) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                TextField(field.placeholder, text: text)
                    .textInputAutocapitalization(field.capitalization)
                    .focused(focus, equals: field)
                    .submitLabel(.done)
                    .accessibilityLabel(field.title)
                    .accessibilityIdentifier(field.identifier)
                    .lilyField()
                OptionalMarker()
                    .padding(.horizontal, edge.inset)
                footnote
                    .padding(.horizontal, edge.inset)
            }
        }
        .id(field)
    }

    /// The field under its name: a detail page's titled block where the fields stand on one, a captioned
    /// control on a step of the flow. The two differ by the title's edge alone.
    @ViewBuilder
    private func captioned(_ title: String, @ViewBuilder content: @escaping () -> some View) -> some View {
        switch edge {
        case .detailPage: DetailSection(title: title, content: content)
        case .flowStep: CaptionedControl(title, content: content)
        }
    }
}

private extension CoachVenueFields.Field {
    var title: String {
        switch self {
        case .venue: AppBranding.Coaches.Place.venueTitle
        case .meetingPoint: AppBranding.Coaches.MeetingPoint.title
        }
    }

    var placeholder: String {
        switch self {
        case .venue: AppBranding.Coaches.Place.venuePlaceholder
        case .meetingPoint: AppBranding.Coaches.MeetingPoint.placeholder
        }
    }

    /// A venue is a name; a meeting point is a few words.
    var capitalization: TextInputAutocapitalization {
        switch self {
        case .venue: .words
        case .meetingPoint: .sentences
        }
    }

    var identifier: String {
        switch self {
        case .venue: AccessibilityIdentifiers.coachVenueName
        case .meetingPoint: AccessibilityIdentifiers.coachMeetingPoint
        }
    }
}

/// The line under one of a coach's fields: what the field is for, or, while what it holds breaks a rule, what
/// is wrong with it. It stands right under the field because a page's own hint, under its last field, is behind
/// the keyboard while the field is typed in.
struct CoachFieldFootnote: View {
    let text: String
    let issue: String?

    var body: some View {
        if let issue {
            WizardIssueHint(message: issue)
        } else {
            Text(text)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
