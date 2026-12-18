import Foundation
import Testing
@testable import lily

/// How the become-a-coach flow ends, over a real profile editor and own-coach store on fakes: the last look, the
/// submit and what it leads on to, the refusals that keep the flow open, the end the flow stands on once the
/// coach is stored, and the ways on from there. Log lines are pinned by count plus fragment.
@MainActor
struct CoachWizardEndTests {
    private let flow = CoachWizardHarness()
    private var harness: CoachHarness { flow.coach }
    private var store: MyCoachStore { flow.store }
    private var registrar: FakePushRegistrar { flow.registrar }
    private var done: Recorded<Coach> { flow.done }
    private var coachings: Recorded<Bool> { flow.coachings }
    private var schedules: Recorded<Bool> { flow.schedules }

    private func makeModel() -> CoachWizardModel { flow.makeModel() }
    private func makeFilledModel() -> CoachWizardModel { flow.makeFilledModel() }

    /// The last look draws the coach the draft would make; a draft without a spot makes none.
    @Test func theLastLookIsTheCoachTheDraftWouldMake() throws {
        let model = makeFilledModel()
        let now = CoachTime.utc("2026-12-07T08:00:00Z")

        let coach = try #require(model.preview(at: now))
        #expect(coach == CoachDraft.fixture().preview(at: now))
        #expect(coach.displayName == TestFixtures.displayName && coach.offers.map(\.name) == ["Lesson"])

        model.editor.draft.area.coordinate = nil
        #expect(model.preview(at: now) == nil)
    }

    /// The last step's button sends the draft. With the coach stored the caller is led on under the flow, which
    /// stands on its end: nothing typed is left to discard, and nothing is sent twice.
    @Test func submitSavesTheDraftLeadsOnAndStandsOnTheEnd() async {
        let model = makeFilledModel()
        model.noteDraftChanged()
        #expect(model.isDirty)

        await model.submit()

        #expect(model.isDone && !model.isLeaving && !model.isSubmitting && harness.ownCoach.savedDrafts == [.fixture()])
        #expect(model.path == [.sports, .about, .offers, .place, .hours, .preview, .done])
        #expect(store.isCoach && done.values.count == 1 && done.values.first == store.coach)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "wizard submitted") == 1)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Coach profile created") == 1)

        model.noteDraftChanged()
        #expect(!model.isDirty && !model.canSubmit, "the stored coach taking the draft's place is no edit")
        await model.submit()
        #expect(harness.ownCoach.savedDrafts.count == 1 && done.values.count == 1)
    }

    /// The end's button leaves onto the Coaching pane, which it asks for itself: what the submit led to may
    /// have been taken by a link or a notice under the flow. It leaves once.
    @Test func theEndLeavesOnceOntoTheCoachingPane() async {
        let model = makeFilledModel()
        model.finish(.coaching)
        #expect(!model.isLeaving && coachings.values.isEmpty, "there is no end to leave before the coach is stored")
        await model.submit()
        #expect(coachings.values.isEmpty, "the submit leads on by its own way")

        model.finish(.coaching)
        model.finish(.schedule)

        #expect(model.isLeaving && coachings.values.count == 1 && schedules.values.isEmpty, "a second way on is not taken")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "wizard left") == 1)
    }

    /// "Block single days" leaves the end for the schedule.
    @Test func theEndsScheduleRowOpensTheSchedule() async {
        let model = makeFilledModel()
        await model.submit()

        model.finish(.schedule)

        #expect(model.isLeaving && schedules.values.count == 1 && done.values.count == 1 && coachings.values.isEmpty)
    }

    /// The end offers the notification permission while it is not granted, once the system said how it stands;
    /// declined, only the system settings turn it on.
    @Test func theEndOffersNotificationsWhileTheyAreNotGranted() async {
        registrar.status = .notDetermined
        let model = makeModel()
        #expect(!model.offersNotifications, "nothing is offered before the system answered")

        await model.notifications?.refresh()
        #expect(model.offersNotifications && !model.notificationsNeedSystemSettings)

        registrar.status = .denied
        await model.notifications?.refresh()
        #expect(model.offersNotifications && model.notificationsNeedSystemSettings)

        registrar.status = .authorized
        await model.notifications?.enable()
        #expect(!model.offersNotifications && !model.notificationsNeedSystemSettings, "granted, the row goes")
    }

    @Test func aFlowWithoutAPermissionToOfferOffersNone() {
        let model = CoachWizardModel(editor: harness.makeEditor(store: store), logger: harness.logger, onDone: done.record)

        #expect(model.notifications == nil && !model.offersNotifications && !model.notificationsNeedSystemSettings)
    }

    @Test func aDraftWithAnIssueIsNotSent() async {
        let model = makeModel()

        await model.submit()

        #expect(!model.isDone && model.path.isEmpty && harness.ownCoach.savedDrafts.isEmpty && done.values.isEmpty)
    }

    /// The store told the popup; the flow stays open on the same draft for another try.
    @Test func aFailedSaveKeepsTheFlowOpen() async {
        harness.ownCoach.writeError = AppError.coachUpdateFailed
        let model = makeFilledModel()

        await model.submit()
        #expect(!model.isDone && done.values.isEmpty && !store.isCoach && model.path.last == .preview)
        #expect(harness.errorCenter.current?.error == .coachUpdateFailed && model.canSubmit)
        #expect(model.editor.draft == .fixture() && !harness.logger.hasLine(in: .coaches, mentioning: "wizard submitted"))

        harness.ownCoach.writeError = nil
        await model.submit()
        #expect(model.isDone && done.values.count == 1 && model.path.last == .done)
    }

    /// The backend asks for a name first: the flow stands on the page that holds the name, two pages into the
    /// walk, and nothing led on.
    @Test func aNameTheBackendAsksForPopsBackToTheAboutPage() async {
        harness.ownCoach.writeError = AppError.displayNameRequired
        let model = makeFilledModel()

        await model.submit()

        #expect(model.path == [.sports, .about] && !model.isDone && !model.isLeaving && done.values.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "sent back to the name") == 1)
    }

    /// The end closed without its button (a sheet swiped down) is no abandonment: the caller is a coach, and
    /// stands on the pane they were led to.
    @Test func closingOnTheEndIsNoAbandonment() async {
        let model = makeFilledModel()

        await model.submit()
        model.noteClosed()

        #expect(model.isDone && done.values.count == 1 && !harness.logger.hasLine(in: .coaches, mentioning: "abandoned"))
    }
}
