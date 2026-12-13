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
/// sports, their place with its meeting point, and whether they show in the coaches list, saved together by
/// the bar's Save (the name through the profile, first); under them the way to their page as others see it. A save the backend refuses
/// for want of a name says so in the popup, and the name field asks for one.
struct CoachingProfileView: View {
    @State private var editor: CoachProfileEditor
    @State private var isPickingSpot = false
    @FocusState private var focusedField: CoachAboutFields.Field?
    @FocusState private var isMeetingPointFocused: Bool
    private let store: any CoachProfileStore

    private typealias Copy = AppBranding.Coaches.Profile

    init(dependencies: AppDependencies) {
        _editor = State(initialValue: dependencies.makeCoachProfileEditor())
        store = dependencies.myCoach
    }

    var body: some View {
        @Bindable var editor = editor
        ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    DetailSection(title: AppBranding.Coaches.Become.aboutTitle) { about }
                    DetailSection(title: Copy.sports) { sports }
                    DetailSection(title: Copy.place) { place }
                    listed
                    // The name's own line stands under its field, and so does the meeting point's.
                    WizardIssueHint(message: pageIssue.map(AppBranding.Coaches.Become.message(for:)))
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
            LocationPickerView(coordinate: Binding(get: { editor.draft.coordinate }, set: { editor.draft.pickSpot($0) }))
        }
        .task { await editor.prepare() }
    }

    private var about: some View {
        @Bindable var editor = editor
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            CoachAboutFields(draft: $editor.draft, focus: $focusedField)
        }
    }

    /// The sports as wrapping chips, up to three: a compact form of the wizard's bubbles for a page of fields.
    private var sports: some View {
        InterestsPicker(offered: AppConfig.Interests.offered,
                        isSelected: { editor.draft.types.contains($0) },
                        toggle: { editor.draft.toggle($0) },
                        prefersChips: true)
    }

    private var place: some View {
        @Bindable var editor = editor
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            CoachPlaceFields(editor: editor) {
                GlassNavigationRow(identifier: AccessibilityIdentifiers.coachPlaceMap, action: { isPickingSpot = true }, label: {
                    PlaceMapRowLabel(placeChosen: editor.draft.placeChosen, hasSpot: editor.draft.coordinate != nil)
                })
            }
            CoachMeetingPointField(draft: $editor.draft, focus: $isMeetingPointFocused)
        }
    }

    /// What the page's one hint says: the first rule the draft breaks that has no line of its own.
    private var pageIssue: CoachDraft.Issue? {
        editor.draft.issues.first { $0 != .meetingPointTooLong }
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
