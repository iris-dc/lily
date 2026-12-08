import Foundation

/// One entry on the become-a-coach flow's navigation path: a step page Next pushes, or a page a step pushes over
/// itself (an offer's editor, a rule's editor, the map). Only the five steps are on the walk; the others are path
/// elements because the flow's stack is bound to this typed path, which disables a link carrying any other value.
nonisolated enum CoachWizardStep: Hashable, Sendable {
    case sports
    case about
    case offers
    case place
    case hours
    /// The editor of the offer with this id, or of a new one.
    case offer(id: String?)
    /// The editor of the rule at this index, or of a new one.
    case rule(index: Int?)
    case map

    /// The pages in walking order.
    static let walk: [CoachWizardStep] = [.sports, .about, .offers, .place, .hours]

    /// The step whose page shows an issue: exhaustive, so a new issue must pick its page before it compiles.
    static func owning(_ issue: CoachDraft.Issue) -> CoachWizardStep {
        switch issue {
        case .typesMissing, .tooManyTypes: .sports
        case .nameMissing, .nameIsPlaceholder, .nameTooLong, .headlineMissing, .headlineTooLong, .aboutTooLong: .about
        case .offersMissing, .tooManyOffers, .offerNameMissing, .offerNameTooLong, .offerLengthInvalid: .offers
        case .placeNameMissing, .placeNameTooLong, .coordinateMissing, .placeNotChosen: .place
        case .hoursInvalid, .tooManyHoursRules: .hours
        }
    }
}

/// The flow's chrome copy, read by `WizardStepScaffold`; the pushed editors and the map draw their own screens and
/// answer their step's title for exhaustiveness alone.
nonisolated extension CoachWizardStep: WizardStep {
    private typealias Copy = AppBranding.Coaches.Become

    var wizardKindTitle: String { AppBranding.Coaches.Find.becomeTitle }

    var wizardTitle: String {
        switch self {
        case .sports: Copy.sportsTitle
        case .about: Copy.aboutTitle
        case .offers, .offer: Copy.offersTitle
        case .place, .map: Copy.placeTitle
        case .hours, .rule: Copy.hoursTitle
        }
    }

    var wizardCaption: String? {
        switch self {
        case .sports: Copy.sportsCaption
        case .about: Copy.aboutCaption
        case .offers: Copy.offersCaption
        case .place: Copy.placeCaption
        case .hours: Copy.hoursCaption
        case .offer, .rule, .map: nil
        }
    }

    var wizardSubmitTitle: String { Copy.submit }
    var wizardSubmitIdentifier: String { AccessibilityIdentifiers.coachWizardSubmit }
}
