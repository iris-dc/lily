import Foundation
import Testing
@testable import lily

/// A coach is listed under the account's display name: the draft judges it by the profile's own limits, the
/// editor fills it from the profile and writes it through the profile's rename before the coach is saved, and the
/// flow leads back to the name when the backend asks for one first.
@MainActor
struct CoachNameTests {
    private let harness = CoachHarness()
    private let done = Recorded<Coach>()
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
    private var repository: FakeMyCoachRepository { harness.ownCoach }
    private var names: FakeDisplayNames { harness.names }
    private var presentedError: AppError? { harness.errorCenter.current?.error }

    private func makeWizard(store: MyCoachStore) -> CoachWizardModel {
        CoachWizardModel(editor: harness.makeEditor(store: store), logger: harness.logger, onDone: done.record)
    }

    private func makeCoachStore() async -> MyCoachStore {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        await store.reload()
        return store
    }

    /// The limits are the profile's, counted in code points; the name is no part of what the coach route takes.
    @Test func theDraftJudgesTheNameByTheProfilesLimits() {
        var draft = CoachDraft.fixture()
        #expect(draft.nameIssues.isEmpty && draft.issues.isEmpty)

        draft.displayName = "   "
        #expect(draft.nameIssues == [.nameMissing] && draft.issues.isEmpty, "the route's own rules do not ask for it")
        draft.displayName = String(repeating: "é", count: AppConfig.DisplayName.length.upperBound)
        #expect(draft.nameIssues.isEmpty)
        draft.displayName += "x"
        #expect(draft.nameIssues == [.nameTooLong] && draft.trimmedDisplayName.codePointCount == 33)
        draft.displayName = " \(AppConfig.DisplayName.backendDefault) "
        #expect(draft.nameIssues == [.nameIsPlaceholder], "the name every account starts under is nobody's own")
        draft.displayName = AppConfig.DisplayName.backendDefault.lowercased()
        #expect(draft.nameIssues.isEmpty, "judged of that name exactly, as the backend judges it")

        for issue in [CoachDraft.Issue.nameMissing, .nameIsPlaceholder, .nameTooLong] {
            #expect(CoachWizardStep.owning(issue) == .about)
        }
        #expect(AppBranding.Coaches.Become.message(for: .nameMissing) == "Enter your name")
        #expect(AppBranding.Coaches.Become.message(for: .nameIsPlaceholder) == AppBranding.DisplayName.defaultSubtitle)
        #expect(AppBranding.Coaches.Become.message(for: .nameTooLong) == AppBranding.DisplayName.tooLong(limit: 32))
        #expect(SaveCoachPayload(draft: .fixture()) != nil, "and it never travels with the coach")
    }

    /// The field starts from the name the caller chose; an account still under the default starts empty, and the
    /// about page's first word is about the name.
    @Test func theFieldStartsFromTheChosenNameAndIsRequired() {
        let named = harness.makeEditor(store: harness.makeMyCoachStore())
        #expect(named.draft.displayName == TestFixtures.displayName && !named.issues.contains(.nameMissing))

        names.chosenName = nil
        let wizard = makeWizard(store: harness.makeMyCoachStore())
        #expect(wizard.editor.draft.displayName.isEmpty && wizard.editor.issues.first == .nameMissing)
        wizard.editor.draft.headline = "Club coach for adults"
        #expect(!wizard.allowsNext(from: .about) && wizard.blockingMessage(on: .about) == "Enter your name")

        wizard.editor.draft.displayName = "Ada"
        #expect(wizard.allowsNext(from: .about) && wizard.blockingMessage(on: .about) == nil)
        wizard.editor.draft.displayName = String(repeating: "a", count: 33)
        #expect(!wizard.allowsNext(from: .about))
    }

    /// The profile may answer after the screen opened: the field takes its name unless the user typed one, and a
    /// name the profile brought is no edit to ask about on Cancel.
    @Test func aNameThatArrivesLaterFillsAnUntouchedFieldAndIsNoEdit() async {
        names.chosenName = nil
        names.loadedName = "Ada Lovelace"
        let wizard = makeWizard(store: harness.makeMyCoachStore())

        await wizard.prepare()
        wizard.noteDraftChanged()
        #expect(wizard.editor.draft.displayName == "Ada Lovelace" && !wizard.isDirty && names.loadCount == 1)

        wizard.editor.draft.displayName = "Ada L."
        wizard.noteDraftChanged()
        #expect(wizard.isDirty, "a typed name is the user's")

        names.chosenName = nil
        names.loadedName = "Grace"
        let typed = harness.makeEditor(store: harness.makeMyCoachStore())
        typed.draft.displayName = "Typed"
        await typed.prepare()
        #expect(typed.draft.displayName == "Typed")
    }

    /// The name goes first, through the profile, and only when the profile does not already hold it.
    @Test func aNameThatIsNewIsRenamedBeforeTheCoachIsSaved() async throws {
        names.chosenName = nil
        let store = harness.makeMyCoachStore()
        let wizard = makeWizard(store: store)
        wizard.editor.draft = .fixture()
        wizard.editor.draft.displayName = "  Ada Lovelace "

        await wizard.submit()

        #expect(names.renames == ["Ada Lovelace"] && repository.savedDrafts.count == 1 && done.values.count == 1)
        #expect(wizard.isDone && wizard.editor.draft.displayName == "Ada Lovelace" && !wizard.editor.hasChanges)

        let again = harness.makeEditor(store: store)
        again.draft.headline = "Another headline"
        #expect(await again.save().coach != nil)
        #expect(names.renames.count == 1, "the profile holds the name: nothing to rename")
    }

    /// A rename the profile refuses (a reserved name, no connection) is reported and nothing reaches the coach.
    @Test func aRenameThatFailsIsReportedAndTheCoachIsNotSent() async {
        names.chosenName = nil
        names.renameError = AppError.contentRejected
        let wizard = makeWizard(store: harness.makeMyCoachStore())
        wizard.editor.draft = .fixture()

        await wizard.submit()

        #expect(names.renames.count == 1 && repository.savedDrafts.isEmpty)
        #expect(repository.loadCount == 1, "asked first whether the caller is a coach; the rename came after")
        #expect(presentedError == .contentRejected && !wizard.isDone && wizard.canSubmit && wizard.path.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "Coach name update failed") == 1)
        #expect(!harness.logger.messages(in: .coaches, at: .error).contains { $0.contains(TestFixtures.displayName) })
    }

    /// The coach profile page: a changed name alone is something to save, and it is saved the same way.
    @Test func aCoachsPageSavesAChangedNameThroughTheProfile() async {
        let store = await makeCoachStore()
        let editor = harness.makeEditor(store: store)
        #expect(!editor.hasChanges && !editor.canSave)

        editor.draft.displayName = "Marta K."
        #expect(editor.hasChanges && editor.canSave)
        #expect(await editor.save().coach != nil)

        #expect(names.renames == ["Marta K."] && repository.savedDrafts.count == 1)
        #expect(!editor.hasChanges && editor.draft.displayName == "Marta K.")
    }

    /// The backend asks for a name first, so the name this device held was stale (set back to the default
    /// elsewhere): the popup says why, the profile is told without a read, the field is emptied and the flow
    /// stands on the page that holds it; the refusal is a state, not a fault. With a name typed, the next try
    /// writes it first.
    @Test func theFlowLeadsBackToTheNameWhenTheBackendAsksForOne() async {
        let wizard = makeWizard(store: harness.makeMyCoachStore())
        wizard.editor.draft = .fixture()
        wizard.path = [.sports, .about, .offers, .place, .hours, .preview]
        repository.writeError = AppError.displayNameRequired

        await wizard.submit()

        #expect(wizard.path == [.sports, .about] && !wizard.isDone && done.values.isEmpty)
        #expect(presentedError == .displayNameRequired)
        #expect(names.unsetNotes == 1 && names.renames.isEmpty && wizard.editor.draft.displayName.isEmpty)
        #expect(!wizard.allowsNext(from: .about) && wizard.blockingMessage(on: .about) == "Enter your name")
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "sent back to the name") == 1)
        #expect(harness.logger.messages(in: .coaches, at: .error).isEmpty)

        repository.writeError = nil
        wizard.editor.draft.displayName = "Ada Lovelace"
        wizard.path = [.sports, .about, .offers, .place, .hours, .preview]
        await wizard.submit()
        #expect(wizard.isDone && done.values.count == 1 && names.renames == ["Ada Lovelace"])
    }

    /// An offer saved at once by a coach whose name the backend no longer holds: the popup says so, and the
    /// coach profile page, opened next, asks for the name before its Save.
    @Test func aCoachWithoutANameIsToldByThePopupAndAskedOnTheProfilePage() async {
        let store = await makeCoachStore()
        let offers = harness.makeEditor(store: store)
        repository.writeError = AppError.displayNameRequired

        let applied = await offers.apply { $0.put(CoachOffer.fixture(id: "trial", name: "Trial", minutes: 30, euros: nil)) }
        #expect(!applied && offers.refusal == nil && presentedError == .displayNameRequired && names.unsetNotes == 1)

        let page = harness.makeEditor(store: store)
        #expect(page.draft.displayName.isEmpty && page.issues.first == .nameMissing && !page.canSave)
        page.draft.displayName = AppConfig.DisplayName.backendDefault
        #expect(page.issues.first == .nameIsPlaceholder && !page.canSave)

        repository.writeError = nil
        page.draft.displayName = "Marta K."
        #expect(page.canSave)
        #expect(await page.save().coach != nil && names.renames == ["Marta K."])
    }
}

/// The mock world keeps the backend's rule: a coach is saved only for an account that chose a name, and is stored
/// under it.
@MainActor
struct MockCoachNameTests {
    @Test func theMockRefusesACoachForAnAccountUnderTheDefaultName() async throws {
        let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
        let logger = SpyLogger()
        let profiles = MockProfileRepository(identity: identity, logger: logger)
        let world = MockCoachRepository(identity: identity, logger: logger, profiles: profiles)

        await #expect(throws: AppError.displayNameRequired) { try await world.save(.fixture()) }
        #expect(try await world.coach() == nil)

        _ = try await profiles.updateDisplayName("Ada Lovelace")
        let saved = try await world.save(.fixture())
        #expect(saved.displayName == "Ada Lovelace" && saved.id == TestFixtures.user.id)
        #expect(try await world.coaches(near: nil, type: nil).contains { $0.displayName == "Ada Lovelace" })
    }

    /// `-mock-coach` makes the caller a coach, who has a name as every coach on the backend has: their edits save.
    @Test func theMockCallerWhoIsACoachHasAName() async throws {
        let coaching = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await coaching.profile.loadIfNeeded()
        await coaching.myCoach.loadIfStale()
        #expect(coaching.profile.chosenName == AppBranding.Groups.Create.mockOwnerName)

        let editor = coaching.makeCoachProfileEditor()
        #expect(editor.issues.isEmpty)
        editor.draft.headline = "Tennis for everyone"
        #expect(await editor.save().coach?.headline == "Tennis for everyone" && coaching.errorCenter.current == nil)
    }

    /// The flow as the composition root wires it: the name typed on the about page becomes the account's, the
    /// coach is stored and listed under it, and the flow lands on Coaching.
    @Test func theFlowNamesTheAccountAndListsTheCoachUnderIt() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.profile.loadIfNeeded()
        await dependencies.myCoach.loadIfStale()
        #expect(dependencies.profile.isDefaultName && dependencies.profile.chosenName == nil)

        let wizard = dependencies.makeCoachWizardModel()
        #expect(wizard.editor.draft.displayName.isEmpty && !wizard.allowsNext(from: .about))
        var draft = CoachDraft.fixture()
        draft.displayName = "Ada Lovelace"
        wizard.editor.draft = draft
        await wizard.submit()

        #expect(wizard.isDone && dependencies.profile.displayName == "Ada Lovelace")
        #expect(dependencies.myCoach.coach?.displayName == "Ada Lovelace" && dependencies.myCoach.isCoach)
        #expect(dependencies.navigation.coachesSegment == .coaching)
        let listed = try await dependencies.coachRepository.coaches(near: nil, type: nil)
        #expect(listed.contains { $0.id == dependencies.identity.currentUserID && $0.displayName == "Ada Lovelace" })
    }

    /// The profile here held a name the backend no longer holds (set back to the default elsewhere): the save is
    /// refused as the backend refuses it, the profile follows without a read and the flow asks for the name.
    @Test func aNameTheBackendNoLongerHoldsIsAskedForAgain() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myCoach.loadIfStale()
        try await dependencies.profile.rename(to: "Ada Lovelace")
        let wizard = dependencies.makeCoachWizardModel()
        wizard.editor.draft = {
            var draft = CoachDraft.fixture()
            draft.displayName = "Ada Lovelace"
            return draft
        }()
        _ = try await dependencies.profileRepository.updateDisplayName(AppConfig.DisplayName.backendDefault)
        wizard.path = [.sports, .about, .offers, .place, .hours, .preview]

        await wizard.submit()

        #expect(!wizard.isDone && wizard.path == [.sports, .about] && !dependencies.myCoach.isCoach)
        #expect(dependencies.errorCenter.current?.error == .displayNameRequired)
        #expect(dependencies.profile.isDefaultName && wizard.editor.draft.displayName.isEmpty)
    }

    /// A coach who renames themselves on Profile is listed under another name: the profile's rename is wired to
    /// the own-coach store, which asks again at its next occasion.
    @Test func aRenameOnProfileReachesTheOwnCoachStore() async throws {
        let coaching = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await coaching.myCoach.loadIfStale()
        var renames = 0
        let wired = try #require(coaching.profile.onRenamed)
        coaching.profile.onRenamed = {
            renames += 1
            wired()
        }

        try await coaching.profile.rename(to: "Marta K.")

        #expect(renames == 1 && coaching.profile.chosenName == "Marta K.")
        #expect(coaching.coachChanges.version == 0, "the rename alone tells no list and starts no read")
    }
}
