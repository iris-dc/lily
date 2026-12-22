import Foundation

/// One entry on the become-a-coach flow's navigation path: a step page Next pushes, a page a step pushes over
/// itself (an offer's editor, a rule's editor, the map, the library, the camera), or the page that stands once
/// the coach is stored. Only the steps are on the walk; the others are path elements because the flow's stack is bound to this typed
/// path, which disables a link carrying any other value.
nonisolated enum CoachWizardStep: Hashable, Sendable {
    /// What coaching on iskra comes to, before anything is asked.
    case intro
    case sports
    case about
    case offers
    case place
    case hours
    /// The coach's photos, where the backend takes them: a step nothing is owed on.
    case photos
    /// The card and the prices as a player will find them; its button sends the draft.
    case preview
    /// The editor of the offer with this id, or of a new one.
    case offer(id: String?)
    /// The editor of the rule at this index, or of a new one.
    case rule(index: Int?)
    case map
    /// The library and the camera the photos step pushes over itself.
    case photoLibrary
    case photoCamera
    /// The end, once the coach is stored: nothing leads back from it.
    case done

    /// The pages in walking order; the photos step stands before the last look only where photos are taken.
    static func walk(photos: Bool) -> [CoachWizardStep] {
        [.intro, .sports, .about, .offers, .place, .hours] + (photos ? [.photos] : []) + [.preview]
    }

    /// The step whose page shows an issue: exhaustive, so a new issue must pick its page before it compiles.
    static func owning(_ issue: CoachDraft.Issue) -> CoachWizardStep {
        switch issue {
        case .typesMissing, .tooManyTypes: .sports
        case .nameMissing, .nameIsPlaceholder, .nameTooLong, .headlineMissing, .headlineTooLong, .aboutTooLong: .about
        case .offersMissing, .tooManyOffers, .offerNameMissing, .offerNameTooLong, .offerLengthInvalid: .offers
        case .placeNameTooLong, .coordinateMissing, .placeNotChosen, .venueSpotNotSet, .meetingPointTooLong: .place
        case .hoursInvalid, .tooManyHoursRules: .hours
        }
    }
}

/// The flow's chrome copy, read by `WizardStepScaffold`; the pushed editors, the map and the end draw their own
/// screens and answer their step's title for exhaustiveness alone.
nonisolated extension CoachWizardStep: WizardStep {
    private typealias Copy = AppBranding.Coaches.Become

    var wizardKindTitle: String { AppBranding.Coaches.Find.becomeTitle }

    var wizardTitle: String {
        switch self {
        case .intro: Copy.introTitle
        case .sports: Copy.sportsTitle
        case .about: Copy.aboutTitle
        case .offers, .offer: Copy.offersTitle
        case .place, .map: Copy.placeTitle
        case .hours, .rule: Copy.hoursTitle
        case .photos, .photoLibrary, .photoCamera: AppBranding.Photos.coachStepTitle
        case .preview: Copy.previewTitle
        case .done: Copy.doneTitle
        }
    }

    var wizardCaption: String? {
        switch self {
        case .sports: Copy.sportsCaption
        case .about: Copy.aboutCaption
        case .offers: Copy.offersCaption
        case .place: Copy.placeCaption
        case .hours: Copy.hoursCaption
        case .photos: AppBranding.Photos.coachStepCaption(limit: AppConfig.Media.coachPhotosMax)
        case .intro, .preview, .offer, .rule, .map, .photoLibrary, .photoCamera, .done: nil
        }
    }

    var wizardSubmitTitle: String { Copy.submit }
    var wizardSubmitIdentifier: String { AccessibilityIdentifiers.coachWizardSubmit }
}
