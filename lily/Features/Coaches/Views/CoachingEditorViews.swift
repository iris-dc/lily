import SwiftUI

/// The Offers page behind the dashboard: the coach's stored offers as the wizard's step lists them, each opening
/// its editor, where a save or a delete is stored at once.
struct CoachingOffersView: View {
    let store: any CoachProfileStore

    private var offers: [CoachOffer] { store.coach?.offers ?? [] }

    var body: some View {
        ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    Text(AppBranding.Coaches.Become.offersCaption)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    CoachOffersList(offers: offers, canAdd: offers.hasRoom) {
                        CoachOfferRoute(offerID: $0)
                    }
                }
                .padding(DesignTokens.Layout.screenMargin)
                .readableColumn()
            }
        }
        .navigationTitle(AppBranding.Coaches.Offers.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
    }
}

/// An offer's editor for a coach: the edit is saved at once, and the page leaves when it landed. The editor is
/// made once per page from the stored coach.
struct CoachingOfferEditor: View {
    @State private var editor: CoachProfileEditor
    private let route: CoachOfferRoute

    init(route: CoachOfferRoute, dependencies: AppDependencies) {
        _editor = State(initialValue: dependencies.makeCoachProfileEditor())
        self.route = route
    }

    var body: some View {
        CoachOfferEditorPage(editor: editor, offerID: route.offerID, standsInWizard: false)
    }
}

/// A rule's editor for a coach: the edit is saved at once, and the page leaves when it landed; the week grid
/// behind it reads the hours again.
struct CoachingRuleEditor: View {
    @State private var editor: CoachProfileEditor
    private let route: CoachRuleRoute

    init(route: CoachRuleRoute, dependencies: AppDependencies) {
        _editor = State(initialValue: dependencies.makeCoachProfileEditor())
        self.route = route
    }

    var body: some View {
        CoachRuleEditorPage(editor: editor, index: route.index, standsInWizard: false)
    }
}

/// The coach profile page: the name the coach is listed under, the headline and the text about them, their
/// sports, the area they work in, the venue and its meeting point, where they have one, and whether they show
/// in the coaches list, saved together by the bar's Save (the name through the profile, first); under them the
/// way to their page as others see it. Every heading and every line that stands outside a field or a card
/// shares one leading edge, a detail page's (`CoachFieldsEdge.detailPage`). A save the backend refuses for want
/// of a name says so in the popup, and the name field asks for one.
struct CoachingProfileView: View {
    @State private var editor: CoachProfileEditor
    @State private var isPickingSpot = false
    @FocusState private var focusedField: CoachAboutFields.Field?
    @FocusState private var venueField: CoachVenueFields.Field?
    private let store: any CoachProfileStore
    /// Whether the backend takes photos, so the way to the coach's is shown.
    private let offersPhotos: Bool

    private typealias Copy = AppBranding.Coaches.Profile

    init(dependencies: AppDependencies) {
        _editor = State(initialValue: dependencies.makeCoachProfileEditor())
        store = dependencies.myCoach
        offersPhotos = dependencies.offersPhotos
    }

    var body: some View {
        @Bindable var editor = editor
        ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    photosRow
                    DetailSection(title: AppBranding.Coaches.Become.aboutTitle) { about }
                    DetailSection(title: Copy.sports) { sports }
                    DetailSection(title: AppBranding.Coaches.Place.areaTitle) { area }
                    CoachVenueFields(draft: $editor.draft, focus: $venueField, edge: .detailPage)
                    listed
                    // The name's own line stands under its field, and so do the venue's and the meeting point's;
                    // the venue's spot's stands under the map's row.
                    WizardIssueHint(message: pageIssue.map(AppBranding.Coaches.Become.message(for:)))
                        .padding(.horizontal, CoachFieldsEdge.detailPage.inset)
                    viewPage
                }
                .padding(DesignTokens.Layout.screenMargin)
                .readableColumn()
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle(AppBranding.Coaches.Dashboard.profile)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(editor.isSaving)
        .hidesTabBarOnCompact()
        .tint(Color.lilyAccent)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                ToolbarSubmitButton(title: AppBranding.Events.Edit.save, isEnabled: editor.canSave || editor.isSaving) {
                    _ = await editor.save()
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.coachProfileSave)
            }
        }
        .navigationDestination(isPresented: $isPickingSpot) {
            LocationPickerView(coordinate: Binding(get: { editor.draft.coordinate }, set: { editor.draft.area.pickSpot($0) }))
        }
        .task { await editor.prepare() }
    }

    /// The way to the coach's photos, which are written apart from this page's Save: how many places are taken,
    /// or what the photos are for while there are none.
    @ViewBuilder private var photosRow: some View {
        if offersPhotos, let coach = store.coach {
            GlassNavigationRow(title: AppBranding.Photos.coachTitle,
                               subtitle: coach.photos.isEmpty
                                   ? AppBranding.Photos.coachRowEmpty
                                   : AppBranding.Photos.count(coach.photos.count, of: AppConfig.Media.coachPhotosMax),
                               systemImage: DesignTokens.Symbols.photoLibrary,
                               value: CoachingDestination.photos,
                               identifier: AccessibilityIdentifiers.coachPhotosRow)
        }
    }

    private var about: some View {
        @Bindable var editor = editor
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            CoachAboutFields(draft: $editor.draft, focus: $focusedField, edge: .detailPage)
        }
    }

    /// The sports as the wizard's bubbles at a form's size, up to three chosen, folded as the event's edit form
    /// folds its type: a page of fields, where every sport at once would take the screen. The picker offers no
    /// "any" entry here, so `nil` never arrives.
    private var sports: some View {
        FoldedTypePicker(offered: AppConfig.Interests.offered,
                         selection: .many(Set(editor.draft.types)),
                         onSelect: { type in if let type { editor.draft.toggle(type) } },
                         identifiers: .init(type: { AccessibilityIdentifiers.interest($0.wireName) },
                                            search: AccessibilityIdentifiers.coachSportsSearch,
                                            fold: AccessibilityIdentifiers.coachSportsExpand))
    }

    /// The area, under its own heading: the search field that reads what the area is called, the way to the map,
    /// and the line that says what the area is for. The venue and its meeting point are sections of their own
    /// after it, each marked optional.
    private var area: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            CoachPlaceFields(editor: editor, edge: .detailPage) {
                GlassNavigationRow(identifier: AccessibilityIdentifiers.coachPlaceMap, action: { isPickingSpot = true }, label: {
                    PlaceMapRowLabel(editor: editor)
                })
            }
            Text(AppBranding.Coaches.Become.placeCaption)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, CoachFieldsEdge.detailPage.inset)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// What the page's one hint says: the first rule the draft breaks that has no line of its own.
    private var pageIssue: CoachDraft.Issue? {
        editor.draft.issues.first { ![.placeNameTooLong, .meetingPointTooLong, .venueSpotNotSet].contains($0) }
    }

    private var listed: some View {
        @Bindable var editor = editor
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            GlassCard {
                Toggle(Copy.listed, isOn: $editor.draft.listed)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachProfileListed)
            }
            Text(Copy.listedFootnote)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, DesignTokens.Spacing.xs)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The coach's own page as anyone opens it, pushed on this stack; it shows what is stored, not the edits here.
    @ViewBuilder private var viewPage: some View {
        if let coach = store.coach {
            GlassNavigationRow(title: Copy.viewPage,
                               systemImage: DesignTokens.Symbols.viewPage,
                               value: CoachDestination(coach: coach),
                               identifier: AccessibilityIdentifiers.coachProfileViewPage)
        }
    }
}
