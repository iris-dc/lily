import Foundation
import Testing
@testable import lily

/// The become-a-coach flow over a real profile editor and own-coach store on fakes: the walk, the gate on each page,
/// the dirty flag behind the discard question, the submit and the logged lines (pinned by count plus fragment).
@MainActor
struct CoachWizardModelTests {
    private let harness: CoachHarness
    private let store: MyCoachStore
    private let location = FakeLocationService()
    private let done = Recorded<Coach>()

    init() {
        let harness = CoachHarness()
        self.harness = harness
        store = harness.makeMyCoachStore()
    }

    private func makeModel() -> CoachWizardModel {
        CoachWizardModel(editor: harness.makeEditor(store: store, location: location),
                         logger: harness.logger,
                         onDone: done.record)
    }

    /// The flow with every page filled in.
    private func makeFilledModel() -> CoachWizardModel {
        let model = makeModel()
        model.editor.draft = .fixture()
        return model
    }

    @Test func theFlowWalksFiveStepsFromTheRoot() {
        let model = makeModel()

        #expect(model.steps == [.sports, .about, .offers, .place, .hours] && model.path.isEmpty)
        #expect(!model.isDirty && !model.isDone && !model.isSubmitting && !model.canSubmit)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "wizard begun") == 1)
    }

    /// Each page answers for its own fields alone: an empty draft holds four of them, the offered hours pass.
    @Test func nextIsGatedByTheIssuesTheStepOwns() {
        let model = makeModel()
        let open = model.steps.map { model.allowsNext(from: $0) }
        #expect(open == [false, false, false, false, true])
        #expect(model.blockingMessage(on: .sports) == AppBranding.Coaches.Become.message(for: .typesMissing))
        #expect(model.blockingMessage(on: .place) == AppBranding.Coaches.Become.message(for: .placeNameMissing))

        model.editor.draft.toggle(.tennis)

        #expect(model.allowsNext(from: .sports) && model.blockingMessage(on: .sports) == nil)
        #expect(!model.allowsNext(from: .about), "the headline is the next page's")
        #expect(model.blockingMessage(on: .hours) == nil)
    }

    /// Only the page on top advances, so a double-tapped Next pushes once; a refused one is logged by its issue.
    @Test func advancePushesOnlyFromThePageOnTopAndLogsARefusedNext() {
        let model = makeModel()

        model.advance(from: .sports)
        #expect(model.path.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .debug, mentioning: "refused Next", "typesMissing") == 1)

        model.editor.draft.toggle(.tennis)
        model.advance(from: .sports)
        model.advance(from: .sports)
        model.advance(from: .offers)
        #expect(model.path == [.about], "a tap from a page that is not on top pushes nothing")
        #expect(harness.logger.count(in: .coaches, at: .debug, mentioning: "refused Next") == 1)

        model.path.append(.offer(id: nil))
        model.advance(from: .about)
        #expect(model.path == [.about, .offer(id: nil)], "a page pushed over a step holds its Next")
    }

    @Test func theWalkReachesTheLastPageAndPopsBackToAnyStep() {
        let model = makeFilledModel()

        for step in model.steps.dropLast() { model.advance(from: step) }
        model.advance(from: .hours)
        #expect(model.path == [.about, .offers, .place, .hours], "the last page has no Next to push")

        model.pop(to: .map)
        #expect(model.path.count == 4, "only a step of the walk can be popped to")
        model.pop(to: .offers)
        #expect(model.path == [.about, .offers])
        model.pop(to: .sports)
        #expect(model.path.isEmpty, "the first step is the stack's root, never a path entry")
    }

    /// An issue that aged on an earlier page holds the submit; the last page's hint names the page to go back to.
    @Test func anIssueOnAnEarlierPageBlocksTheSubmitAndNamesItsStep() {
        let model = makeFilledModel()
        #expect(model.canSubmit && model.blockedEarlierStep(before: .hours) == nil)

        model.editor.draft.headline = " "
        model.editor.draft.locationName = ""

        #expect(!model.canSubmit && model.blockedEarlierStep(before: .hours) == .about, "the earliest one")
        #expect(model.blockedEarlierStep(before: .place) == .about && model.blockedEarlierStep(before: .about) == nil)
        #expect(model.blockedEarlierStep(before: .map) == nil, "a pushed page is no step of the walk")
        #expect(model.blockingMessage(on: .about) == AppBranding.Coaches.Become.message(for: .headlineMissing))
    }

    /// The flow's own proposal of a spot is nothing to ask about before closing; what the user did is, and stays so.
    @Test func theProposedSpotIsNotAnEditButAPickedSportIs() async {
        location.result = AppConfig.Location.mockCenter
        let model = makeModel()

        await model.prepare()
        model.noteDraftChanged()
        #expect(model.editor.draft.coordinate == AppConfig.Location.mockCenter && !model.isDirty)

        model.editor.draft.toggle(.tennis)
        model.noteDraftChanged()
        #expect(model.isDirty)
        model.editor.draft.toggle(.tennis)
        model.noteDraftChanged()
        #expect(model.isDirty, "the flag stays latched")
    }

    @Test func aSpotSetOnTheMapIsAnEdit() {
        let model = makeModel()

        model.editor.draft.pickSpot(AppConfig.Location.mockCenter)
        model.noteDraftChanged()

        #expect(model.isDirty)
    }

    @Test func submitSavesTheDraftAndLeadsOnWithTheCoach() async {
        let model = makeFilledModel()

        await model.submit()

        #expect(model.isDone && !model.isSubmitting && harness.ownCoach.savedDrafts == [.fixture()])
        #expect(store.isCoach && done.values.count == 1 && done.values.first == store.coach)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "wizard submitted") == 1)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Coach profile created") == 1)
    }

    @Test func aDraftWithAnIssueIsNotSent() async {
        let model = makeModel()

        await model.submit()

        #expect(!model.isDone && harness.ownCoach.savedDrafts.isEmpty && done.values.isEmpty)
    }

    /// The store told the popup; the flow stays open on the same draft for another try.
    @Test func aFailedSaveKeepsTheFlowOpen() async {
        harness.ownCoach.writeError = AppError.coachUpdateFailed
        let model = makeFilledModel()

        await model.submit()
        #expect(!model.isDone && done.values.isEmpty && !store.isCoach)
        #expect(harness.errorCenter.current?.error == .coachUpdateFailed && model.canSubmit)
        #expect(model.editor.draft == .fixture() && !harness.logger.hasLine(in: .coaches, mentioning: "wizard submitted"))

        harness.ownCoach.writeError = nil
        await model.submit()
        #expect(model.isDone && done.values.count == 1)
    }

    @Test func closingWithoutACoachLogsAbandonedOnce() {
        let model = makeModel()

        model.noteClosed()
        model.noteClosed()

        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "wizard abandoned") == 1)
    }

    @Test func closingAfterTheSubmitIsNoAbandonment() async {
        let model = makeFilledModel()

        await model.submit()
        model.noteClosed()

        #expect(model.isDone && !harness.logger.hasLine(in: .coaches, mentioning: "abandoned"))
    }

    /// Every rule a draft can break shows on a page of the walk with a line to say so, and a draft names its
    /// issues in the order the pages ask.
    @Test func everyIssueHasAStepOfTheWalkAndAMessage() {
        for issue in CoachDraft.Issue.allCases {
            #expect(CoachWizardStep.walk.contains(CoachWizardStep.owning(issue)), "\(issue)")
            #expect(!AppBranding.Coaches.Become.message(for: issue).isEmpty, "\(issue)")
        }
        let owners = CoachDraft(timeZone: .gmt).issues.map(CoachWizardStep.owning)
        #expect(owners == [.sports, .about, .offers, .place, .place])
    }

    /// A width change makes the flow's pages again from the path, so what is typed on a pushed editor is the
    /// model's while that entry stands on the path, and goes when the editor leaves it.
    @Test func whatIsTypedOnAPushedEditorOutlivesItsPageAndGoesWithItsEntry() {
        let model = makeFilledModel()
        let offerPage = CoachWizardStep.offer(id: nil)
        var offer = model.editor.offerDraft(id: nil)
        offer.name = "Doubles clinic"

        model.keep(offer, on: offerPage)
        #expect(model.typedOffer(on: offerPage) == nil, "nothing is kept for a page that is not on the path")

        model.path = [.about, .offers, offerPage]
        model.keep(offer, on: offerPage)
        #expect(model.typedOffer(on: offerPage) == offer, "a page made again starts from what was typed")

        model.path.removeLast()
        #expect(model.typedOffer(on: offerPage) == nil, "backed out of, the next new offer starts empty")

        let rulePage = CoachWizardStep.rule(index: 0)
        var rule = model.editor.ruleDraft(at: 0)
        rule.toggle(day: 7)
        model.path = [.about, .offers, .place, .hours, rulePage]
        model.keep(rule, on: rulePage)
        #expect(model.typedRule(on: rulePage) == rule)

        model.pop(to: .hours)
        #expect(model.typedRule(on: rulePage) == nil, "and so does a rule's editor")
    }
}
