import SwiftUI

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
            if let issue = draft.nameIssues.first {
                WizardIssueHint(message: Copy.message(for: issue))
            } else {
                Text(AppBranding.DisplayName.footer)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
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
        }
    }
}

/// Where the coach works, picked as an event's place is: the name field with the geocoder's suggestions in one
/// card right under it, the optional detail line, then the caller's pick-on-map row (the wizard pushes its own
/// path element, the profile page its own destination).
struct CoachPlaceFields<MapRow: View>: View {
    @Bindable var editor: CoachProfileEditor
    @ViewBuilder let mapRow: () -> MapRow
    /// The geocoder's places for the typed name, filled by `PlaceNameField`'s debounced machinery.
    @State private var suggestions: [PlaceSuggestion] = []

    var body: some View {
        PlaceNameField(name: $editor.draft.locationName,
                       identifier: AccessibilityIdentifiers.coachPlaceName,
                       suggestions: $suggestions,
                       query: { editor.draft.placeSuggestionQuery },
                       search: { await editor.placeSuggestions(for: $0) })
            .lilyField()
        if !suggestions.isEmpty {
            GlassCard {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    PlaceSuggestionRows(suggestions: suggestions) { suggestion in
                        editor.draft.apply(suggestion)
                        suggestions = []
                    }
                }
            }
        }
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            PlaceDetailField(detail: $editor.draft.locationDetail, identifier: AccessibilityIdentifiers.coachPlaceDetail)
                .lilyField()
            OptionalMarker()
        }
        mapRow()
    }
}
