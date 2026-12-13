import Foundation
import Testing
@testable import lily

/// The become-a-coach flow is for someone the backend has answered is no coach: it is not offered while that read
/// is out or failed, and what it sends can never take the place of a stored profile.
@MainActor
struct CoachWizardGuardTests {
    private let harness = CoachHarness()
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
    private var repository: FakeMyCoachRepository { harness.ownCoach }

    private func makeEditor(store: MyCoachStore) -> CoachProfileEditor {
        harness.makeEditor(store: store)
    }

    /// A draft that has everything a coach needs, as the flow's last step holds it.
    private func fill(_ editor: CoachProfileEditor) {
        editor.draft = .fixture()
    }

    /// A coach on a device that has not heard of it yet: the flow was begun before the own-coach read answered.
    @Test func aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        let editor = makeEditor(store: store)
        #expect(editor.isNew, "the store knew of no coach when the flow began")
        fill(editor)
        editor.draft.displayName = "Another Name"
        #expect(editor.issues.isEmpty)

        let saved = await editor.save()

        #expect(saved == .existing(own) && repository.savedDrafts.isEmpty, "nothing was sent over the stored profile")
        #expect(harness.names.renames.isEmpty, "nor was the account renamed for a flow that made no coach")
        #expect(repository.stored == own && store.coach == own, "and the store now knows the coach")
    }

    /// The own-coach read failed: nobody knows whether a profile is stored, so nothing may be sent.
    @Test func aFlowWhoseOwnCoachReadFailsSendsNothing() async {
        repository.stored = own
        repository.loadError = AppError.network
        let store = harness.makeMyCoachStore()
        let editor = makeEditor(store: store)
        fill(editor)

        let saved = await editor.save()

        #expect(saved == .notStored && repository.savedDrafts.isEmpty && repository.stored == own)
        #expect(harness.errorCenter.current != nil, "the failed read is the popup's to tell")
    }

    /// The flow ends on the coach the caller already has: the Coaching pane, with nothing sent. It closes at
    /// once, with no end to stand on, since it made no coach.
    @Test func theFlowOfSomeoneWhoTurnsOutToBeACoachLeadsOnToTheirCoach() async {
        repository.stored = own
        let done = Recorded<Coach>()
        let editor = makeEditor(store: harness.makeMyCoachStore())
        let wizard = CoachWizardModel(editor: editor, logger: harness.logger, onDone: done.record)
        fill(editor)

        await wizard.submit()

        #expect(wizard.isDone && done.values == [own] && repository.savedDrafts.isEmpty)
        #expect(wizard.isLeaving && wizard.path.isEmpty, "the shell leaves; the end is a new coach's")
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "the caller is a coach already") == 2)
    }

    /// The card under Find's list: a guest's way to sign in, and otherwise only for a caller the backend has
    /// answered is no coach.
    @Test func theWayIntoCoachingIsOfferedOnlyOnceTheBackendSaidNoCoach() async {
        let store = harness.makeMyCoachStore()
        #expect(store.offersBecomingCoach(signedIn: false), "a guest is offered the way to sign in")
        #expect(!store.offersBecomingCoach(signedIn: true), "the own-coach read has not answered")

        repository.loadError = AppError.network
        await store.loadIfStale()
        #expect(!store.offersBecomingCoach(signedIn: true), "nor after it failed")

        repository.loadError = nil
        await store.reload()
        #expect(store.offersBecomingCoach(signedIn: true), "the backend said no coach")

        repository.stored = own
        await store.reload()
        #expect(!store.offersBecomingCoach(signedIn: true), "a coach has the Coaching pane instead")
    }

    /// Someone the backend answered is no coach is created as before.
    @Test func someoneWhoIsNoCoachIsCreated() async {
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()
        let editor = makeEditor(store: store)
        fill(editor)

        let saved = await editor.save()

        #expect(saved.coach != nil && repository.savedDrafts.count == 1 && store.isCoach)
    }
}
