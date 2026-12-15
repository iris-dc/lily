import Foundation
import Testing
@testable import lily

/// The caller's coach profile as a draft: a new one the wizard fills and sends at its end, a coach's whose offers and
/// rules are saved one edit at a time and whose profile page has a Save of its own.
@MainActor
struct CoachProfileEditorTests {
    private static let spot = Coordinate(latitude: 54.352, longitude: 18.6466)
    private static let trial = CoachOffer.fixture(id: "trial", name: "Trial", minutes: 30, euros: nil)

    private let harness = CoachHarness()
    private let location = FakeLocationService()
    private let geocoder = FakeGeocodingService()
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
    private var repository: FakeMyCoachRepository { harness.ownCoach }
    private var presentedError: AppError? { harness.errorCenter.current?.error }

    private func makeEditor(store: MyCoachStore, currency: String = "EUR") -> CoachProfileEditor {
        harness.makeEditor(store: store, location: location, geocoder: geocoder, currency: currency)
    }

    /// The store of a caller who is a coach already, loaded.
    private func makeCoachStore(now: @escaping () -> Date = { .now }) async -> MyCoachStore {
        repository.stored = own
        let store = harness.makeMyCoachStore(now: now)
        await store.reload()
        return store
    }

    @Test func someoneWhoIsNoCoachStartsFromAnEmptyDraftWithTheFirstRuleOffered() {
        let editor = makeEditor(store: harness.makeMyCoachStore())

        #expect(editor.isNew && editor.draft.timeZone == "Europe/Berlin" && editor.draft.weeklyHours == [.firstOffered])
        #expect(editor.draft.types.isEmpty && editor.draft.offers.isEmpty && editor.draft.listed)
        #expect(editor.issues == [.typesMissing, .headlineMissing, .offersMissing, .coordinateMissing])
        #expect(editor.hasChanges && !editor.canSave && !editor.isSaving)
    }

    /// A new coach is proposed the device's position; the proposal is asked for once and never replaces a spot.
    @Test func prepareProposesTheDevicesPositionAndKeepsAChosenSpot() async {
        location.result = AppConfig.Location.mockCenter
        let editor = makeEditor(store: harness.makeMyCoachStore())

        await editor.prepare()
        await editor.prepare()
        #expect(editor.draft.coordinate == AppConfig.Location.mockCenter && !editor.draft.area.isChosen)
        #expect(editor.draft.areaIssues == [.placeNotChosen], "a proposed spot is no area yet")
        #expect(location.callCount == 1, "a draft that has a spot asks for none")

        let chosen = makeEditor(store: harness.makeMyCoachStore())
        chosen.draft.area.pickSpot(Self.spot)
        await chosen.prepare()
        #expect(chosen.draft.coordinate == Self.spot && location.callCount == 1)
    }

    @Test func withoutAPositionTheSpotIsLeftToTheMap() async {
        let editor = makeEditor(store: harness.makeMyCoachStore())

        await editor.prepare()

        #expect(editor.draft.coordinate == nil && location.callCount == 1)
        #expect(harness.logger.count(in: .location, at: .debug, mentioning: "No position") == 1)
    }

    /// A venue name finds the one nearby: around the draft's spot, else around where the user stands.
    @Test func placeLookupsAreBiasedToTheSpotElseToTheUsersPosition() async {
        location.result = AppConfig.Location.mockCenter
        let editor = makeEditor(store: harness.makeMyCoachStore())
        await editor.prepare()
        editor.draft.area.pickSpot(nil)

        _ = await editor.placeSuggestions(for: "Tennis")
        editor.draft.area.pickSpot(Self.spot)
        _ = await editor.placeSuggestions(for: "Tennis")

        let biases: [Coordinate?] = [AppConfig.Location.mockCenter, Self.spot]
        #expect(geocoder.suggestionQueries == ["Tennis", "Tennis"] && geocoder.suggestionBiases == biases)
    }

    /// The area is stored as a spot alone. What its surroundings are called is asked of the device at an area's
    /// grain, once per spot and only of a spot the coach chose; the last name stays on the row while the next is
    /// awaited, and none of it is part of what is saved.
    @Test func theAreaIsNamedOnTheDeviceOncePerSpotAndOnlyOnceChosen() async {
        location.result = AppConfig.Location.mockCenter
        geocoder.localityResult = " Mitte "
        let editor = makeEditor(store: harness.makeMyCoachStore())
        await editor.prepare()

        await editor.nameArea()
        #expect(editor.areaName == nil && editor.areaToName == nil, "a proposed spot is no area to name")
        #expect(geocoder.localityCoordinates.isEmpty, "and nothing to ask about")
        editor.draft.area.pickSpot(AppConfig.Location.mockCenter)
        await editor.nameArea()
        await editor.nameArea()
        #expect(editor.areaName == "Mitte" && geocoder.localityCoordinates == [AppConfig.Location.mockCenter])
        #expect(geocoder.reversedCoordinates.isEmpty, "by its town, never by an address")

        editor.draft.area.pickSpot(Self.spot)
        #expect(editor.areaName == "Mitte" && editor.areaToName == Self.spot, "the last name stays while the next is awaited")
        geocoder.localityResult = nil
        await editor.nameArea()
        #expect(editor.areaName == nil && geocoder.localityCoordinates.count == 2, "a spot nobody names has no name")
        #expect(harness.logger.count(in: .location, at: .debug, mentioning: "area was named") == 1)
        #expect(harness.logger.count(in: .location, at: .debug, mentioning: "area has no name") == 1)
    }

    /// A coach's own page starts from the stored spot, named for them on the row and in the search field.
    @Test func aStoredCoachsAreaIsNamedForTheCoachAndIsNothingToSave() async {
        geocoder.localityResult = "Tiergarten"
        let editor = makeEditor(store: await makeCoachStore())
        #expect(editor.draft.area.locationName.isEmpty, "until the device has named the area")

        await editor.nameArea()
        #expect(editor.areaName == "Tiergarten" && editor.draft.area.locationName == "Tiergarten")
        #expect(!editor.hasChanges && !editor.canSave, "a name the editor filled in is no edit")
        editor.draft.area.locationName = "Wrz"
        #expect(!editor.hasChanges && !editor.canSave, "words typed to find another area change nothing yet")
    }

    /// Until the wizard sends the draft, an edit only changes it, even one that breaks a rule.
    @Test func anEditOfANewDraftChangesItAndSendsNothing() async {
        let editor = makeEditor(store: harness.makeMyCoachStore())

        let added = await editor.apply { $0.put(Self.trial) }
        let removed = await editor.apply { $0.weeklyHours.removeAll() }

        #expect(added && removed && editor.draft.offers == [Self.trial] && editor.draft.weeklyHours.isEmpty)
        #expect(repository.savedDrafts.isEmpty && editor.refusal == nil && editor.isNew)
    }

    /// A coach's edit goes to the backend at once, and the draft follows the coach it stored.
    @Test func aCoachsEditIsSavedAtOnce() async {
        let store = await makeCoachStore()
        let editor = makeEditor(store: store)
        #expect(!editor.isNew && !editor.hasChanges && editor.draft == harness.draft(of: own))

        let applied = await editor.apply { $0.put(Self.trial) }

        #expect(applied && repository.savedDrafts.count == 1 && repository.savedDrafts.first?.offers.count == 2)
        #expect(editor.draft.offers == own.offers + [Self.trial] && store.coach?.offers.count == 2)
        #expect(!editor.hasChanges && !editor.isSaving && presentedError == nil)

        let unchanged = await editor.apply { _ in }
        #expect(unchanged && repository.savedDrafts.count == 1, "an edit that changes nothing is not sent")
    }

    /// The list always shows what is stored: an edit the backend would refuse never reaches it or the draft.
    @Test func aCoachsEditThatBreaksARuleIsRefused() async {
        let editor = makeEditor(store: await makeCoachStore())

        let refused = await editor.apply { $0.offers.removeAll() }
        #expect(!refused && editor.refusal == .offersMissing && repository.savedDrafts.isEmpty)
        #expect(editor.draft.offers == own.offers)

        let applied = await editor.apply { $0.put(Self.trial) }
        #expect(applied && editor.refusal == nil, "the next edit clears the refusal")
    }

    @Test func aCoachsEditThatFailsToSaveKeepsTheDraftAsStored() async {
        let editor = makeEditor(store: await makeCoachStore())
        repository.writeError = AppError.coachUpdateFailed

        let applied = await editor.apply { $0.put(Self.trial) }

        #expect(!applied && presentedError == .coachUpdateFailed && repository.savedDrafts.count == 1)
        #expect(editor.draft == harness.draft(of: own) && !editor.hasChanges && !editor.isSaving)
    }

    /// The wizard's last step: nothing goes while an issue stands, then the whole draft does.
    @Test func saveSendsTheWholeDraftOnceItHasNoIssue() async throws {
        let store = harness.makeMyCoachStore()
        let editor = makeEditor(store: store)

        let refused = await editor.save()
        #expect(refused == .notStored && repository.savedDrafts.isEmpty && presentedError == nil)

        editor.draft = .fixture()
        #expect(editor.canSave)
        let saved = await editor.save()
        let coach = try #require(saved.coach)
        #expect(harness.names.renames.isEmpty, "the profile already holds the name")

        #expect(repository.savedDrafts == [.fixture()] && store.coach == coach && coach.id == TestFixtures.user.id)
        #expect(!editor.isNew && !editor.hasChanges && !editor.canSave && editor.draft == harness.draft(of: coach))
    }

    /// The coach profile page's Save is offered only for a draft that says something new and breaks no rule.
    @Test func aCoachsPageSavesOnlyWhatChangedAndIsValid() async {
        let store = await makeCoachStore()
        let editor = makeEditor(store: store)

        editor.draft.area.pickSpot(own.coordinate)
        #expect(!editor.hasChanges && !editor.canSave, "the same spot set another way is nothing to save")
        editor.draft.headline = "  "
        #expect(editor.hasChanges && !editor.canSave)
        editor.draft.headline = "Tennis for everyone"
        #expect(editor.hasChanges && editor.canSave)

        let saved = await editor.save()
        #expect(saved.coach?.headline == "Tennis for everyone" && store.coach?.headline == "Tennis for everyone")
        #expect(repository.savedDrafts.count == 1 && !editor.hasChanges && !editor.canSave)
    }

    @Test func theOfferAndRuleEditorsStartFromTheDraftsOwnOrFromNewOnes() async {
        let editor = makeEditor(store: await makeCoachStore(), currency: "PLN")
        let lesson = own.offers[0]

        let stored = editor.offerDraft(id: lesson.id)
        #expect(stored.id == lesson.id && stored.name == lesson.name && stored.amount == 45 && stored.currencyCode == "EUR")
        let fresh = editor.offerDraft(id: nil)
        #expect(fresh.name.isEmpty && fresh.currencyCode == "PLN" && fresh.id != lesson.id, "priced in the user's currency")
        #expect(editor.offerDraft(id: "no-such-offer").name.isEmpty)

        #expect(editor.ruleDraft(at: 0) == HoursRuleDraft(rule: .fixture()))
        #expect(editor.ruleDraft(at: nil) == HoursRuleDraft() && editor.ruleDraft(at: 7) == HoursRuleDraft())
    }

    /// An edit never starts from the last launch's snapshot, and never loses what the coach already typed.
    @Test func prepareAdoptsAFresherCoachOnlyWhileNothingWasEdited() async {
        let clock = DateClock()
        let store = await makeCoachStore(now: { clock.now })
        let editor = makeEditor(store: store)
        var elsewhere = CoachDraft(coach: own)
        elsewhere.headline = "Tennis for everyone"
        repository.stored = own.saving(elsewhere, at: own.coordinate)
        clock.advance(by: AppConfig.Lists.staleAfter)

        await editor.prepare()
        #expect(editor.draft.headline == "Tennis for everyone" && !editor.hasChanges)
        #expect(location.callCount == 0, "a coach's spot is their own, never a proposal")

        editor.draft.about = "Typed here"
        repository.stored = own
        clock.advance(by: AppConfig.Lists.staleAfter)
        await editor.prepare()
        #expect(editor.draft.about == "Typed here" && editor.draft.headline == "Tennis for everyone" && editor.hasChanges)
        #expect(store.coach == own, "the store moved on; the edit stayed")
    }
}
