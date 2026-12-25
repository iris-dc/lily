import Foundation
import Observation

/// The caller's coach profile as a draft, the one model behind every screen that edits it: the become-a-coach
/// wizard fills a new one and sends it at its end; behind the dashboard the offers and the weekly rules are saved
/// one edit at a time and the coach profile page with its own Save. The draft judges itself (`CoachDraft.issues`,
/// `nameIssues`); the writes are the own-coach store's, which reports its failures. The name the coach is listed
/// under is the account's display name: the field starts from the profile's, and a save of the whole draft
/// writes a name that is new or was never chosen through the profile's one rename first, so the coach is stored
/// under it. A save the backend refuses for want of a name says the name here was stale: the profile is told and
/// the field asks again. The area the coach works in is stored as a spot alone; what the spot is called is asked
/// of the device's geocoder and shown to the coach, never sent (`+Area`).
@Observable
final class CoachProfileEditor {
    var draft: CoachDraft
    private(set) var isSaving = false
    /// Why the last single edit was not saved: the draft it would have made breaks a rule. Cleared by the next one.
    private(set) var refusal: CoachDraft.Issue?
    /// The draft as the stored coach reads; `nil` for someone who is no coach yet.
    private var saved: CoachDraft?
    /// The user's position as `prepare()` read it: the place lookups' bias while the draft has no spot of its own.
    private var position: Coordinate?
    /// What the geocoder calls a spot of the draft's, with the spot it was asked about (`+Area`).
    var namedArea: NamedArea?
    /// The name the field was last filled with from the profile; a draft still showing it is untouched, so a
    /// later answer may refill it, and it is no edit of the user's.
    private(set) var filledName: String

    private let store: any CoachProfileStore
    private let names: any DisplayNaming
    private let locationService: any LocationService
    let geocoder: any GeocodingService
    private let currencyCode: () -> String
    private let errorCenter: ErrorCenter
    let logger: any Logging

    /// Starts from the stored coach, or, for someone who is no coach yet, from an empty draft in the device's zone
    /// with the first rule of general availability offered.
    init(store: any CoachProfileStore,
         names: any DisplayNaming,
         services: Services,
         errorCenter: ErrorCenter,
         logger: any Logging,
         timeZone: TimeZone = .current) {
        self.store = store
        self.names = names
        locationService = services.location
        geocoder = services.geocoder
        currencyCode = services.currencyCode
        self.errorCenter = errorCenter
        self.logger = logger
        let name = names.chosenName ?? ""
        filledName = name
        if let coach = store.coach {
            var stored = CoachDraft(coach: coach)
            stored.displayName = name
            (draft, saved) = (stored, stored)
        } else {
            var fresh = CoachDraft(timeZone: timeZone)
            fresh.displayName = name
            fresh.weeklyHours = [.firstOffered]
            draft = fresh
        }
    }

    /// What the draft's place and prices lean on: the device's position, the geocoder and the user's currency.
    struct Services {
        let location: any LocationService
        let geocoder: any GeocodingService
        let currencyCode: () -> String
    }

    /// Nobody's coach yet: the edits stay in the draft until the wizard sends it.
    var isNew: Bool { saved == nil }
    /// Everything that keeps the whole draft from being saved: the name first, as the about page asks it first.
    var issues: [CoachDraft.Issue] { draft.nameIssues + draft.issues }
    /// Whether the draft says anything the stored coach does not.
    var hasChanges: Bool { saved.map { !draft.hasSameContent(as: $0) } ?? true }
    var canSave: Bool { !isSaving && issues.isEmpty && hasChanges }

    /// The name field is filled with the profile's name once it is known, unless the user typed one meanwhile.
    /// A new coach is proposed the device's position as their spot, as a new group is; a spot already chosen is
    /// kept. A coach's draft is brought up to the backend's answer while nothing was edited yet, so an edit never
    /// starts from the last launch's snapshot.
    func prepare() async {
        await fillName()
        guard isNew else {
            await store.loadIfStale()
            if let coach = store.coach, draft == saved { adopt(coach) }
            return
        }
        guard draft.coordinate == nil else { return }
        let position = await locationService.currentLocation()
        self.position = position
        if draft.coordinate == nil { draft.area.coordinate = position }
        logger.debug(.location, position == nil ? "No position for the new coach; the spot is set on the map"
                                                : "New coach proposed at the user's position")
    }

    /// Biased to the draft's spot, else the user's position, so a venue name finds the one nearby.
    func placeSuggestions(for query: String) async -> [PlaceSuggestion] {
        await geocoder.suggestions(for: query, near: draft.coordinate ?? position)
    }

    /// The editor's draft of the offer with `id`, or of a new one in the user's currency.
    func offerDraft(id: String?) -> CoachOfferDraft {
        let currency = currencyCode()
        guard let offer = draft.offers.first(where: { $0.id == id }) else { return CoachOfferDraft(currencyCode: currency) }
        return CoachOfferDraft(offer: offer, currencyCode: currency)
    }

    /// The editor's draft of the rule at `index`, or of a new one.
    func ruleDraft(at index: Int?) -> HoursRuleDraft {
        guard let index, draft.weeklyHours.indices.contains(index) else { return HoursRuleDraft() }
        return HoursRuleDraft(rule: draft.weeklyHours[index])
    }

    /// One edit of the offers or the rules. For someone who is no coach yet it changes the draft and nothing is
    /// sent. A coach's edit is saved at once: the draft with the edit goes to the backend, and the editor's own
    /// draft follows only once it landed, so the list always shows what is stored. Answers whether the edit stands.
    func apply(_ change: (inout CoachDraft) -> Void) async -> Bool {
        guard !isSaving else { return false }
        var changed = draft
        change(&changed)
        guard !isNew else {
            draft = changed
            return true
        }
        refusal = changed.issues.first
        guard refusal == nil else { return false }
        guard changed != draft else { return true }
        isSaving = true
        defer { isSaving = false }
        return await send(changed).coach != nil
    }

    /// Sends the whole draft: the wizard's last step and the coach profile page's Save. A name that is new, or
    /// that the account never chose, goes first through the profile's rename, so the coach is stored under it
    /// and the profile agrees; a rename that failed was reported here and nothing else is sent. A new coach's
    /// draft is a create: the store first asks whether the caller is a coach already, and for one who is nothing
    /// is sent, the name included. Answers how the save ended; a failure was reported.
    func save() async -> CoachSaveOutcome {
        guard !isSaving, issues.isEmpty else { return .notStored }
        isSaving = true
        defer { isSaving = false }
        if isNew { return settle(await store.create(draft, after: saveName)) }
        guard await saveName() else { return .notStored }
        return settle(await store.save(draft))
    }

    private func send(_ outgoing: CoachDraft) async -> CoachSaveOutcome {
        settle(await store.save(outgoing))
    }

    /// What a save's answer means for the draft: the stored coach becomes it. A save the backend refuses for
    /// want of a name says the name held here was stale: the profile is told, and a field that still showed
    /// that name is emptied, so the page asks for one.
    private func settle(_ outcome: CoachSaveOutcome) -> CoachSaveOutcome {
        if case .stored(let coach) = outcome { adopt(coach) }
        if outcome == .nameRequired {
            names.noteNameIsUnset()
            refillName()
        }
        return outcome
    }

    /// The draft as the stored coach reads, under the name the profile holds and with the area's search field
    /// holding the name the area was last given, which stays there, as on the row, while the stored spot's own
    /// is awaited (`+Area`).
    private func adopt(_ coach: Coach) {
        var stored = CoachDraft(coach: coach)
        stored.displayName = names.chosenName ?? ""
        stored.area.locationName = namedArea?.name ?? ""
        filledName = stored.displayName
        (draft, saved) = (stored, stored)
    }

    /// A change the editor makes to its own draft that is none of the coach's, such as the area's name in its
    /// search field: a draft that read as the stored coach still does, so nothing asks to be saved and a
    /// fresher coach is still adopted.
    func fill(_ change: (inout CoachDraft) -> Void) {
        let readsAsStored = draft == saved
        change(&draft)
        if readsAsStored { saved = draft }
    }

    /// Reads the profile when it is not known yet and fills the name field with its name. The stored draft
    /// follows, so a name the profile brought is no change.
    private func fillName() async {
        await names.loadIfNeeded()
        refillName()
    }

    /// The field follows the profile's name while it still shows the name it was last filled with.
    private func refillName() {
        let name = names.chosenName ?? ""
        guard name != filledName, draft.displayName == filledName else { return }
        draft.displayName = name
        saved?.displayName = name
        filledName = name
    }

    /// Writes the name through the profile unless the profile already holds it. Answers whether the coach may
    /// be saved under it.
    private func saveName() async -> Bool {
        let name = draft.trimmedDisplayName
        guard names.chosenName != name else { return true }
        do {
            try await names.rename(to: name)
            return true
        } catch {
            guard !AppError.isCancellation(error) else { return false }
            let level: LogLevel = (error as? AppError)?.isRateLimit == true ? .warning : .error
            logger.log(level, .coaches, "Coach name update failed: \(error)")
            errorCenter.report(error)
            return false
        }
    }
}
