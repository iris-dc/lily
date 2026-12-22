import Foundation
import Testing
@testable import lily

/// The become-a-coach flow over a real profile editor and own-coach store on fakes: the walk from the page that
/// asks nothing to the last look, the gate on each page, the dirty flag behind the discard question and the logged
/// lines (pinned by count plus fragment). The submit and the flow's end are `CoachWizardEndTests`.
@MainActor
struct CoachWizardModelTests {
    private let flow = CoachWizardHarness()
    private var harness: CoachHarness { flow.coach }
    private var location: FakeLocationService { flow.location }

    private func makeModel() -> CoachWizardModel { flow.makeModel() }
    private func makeFilledModel() -> CoachWizardModel { flow.makeFilledModel() }

    @Test func theFlowWalksSevenStepsFromThePageThatAsksNothing() {
        let model = makeModel()

        #expect(model.steps == [.intro, .sports, .about, .offers, .place, .hours, .preview] && model.path.isEmpty)
        #expect(!model.isDirty && !model.isDone && !model.isLeaving && !model.isSubmitting && !model.canSubmit)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "wizard begun") == 1)
    }

    /// Each page answers for its own fields alone: an empty draft holds four of them; the first page and the last
    /// look ask nothing, and the offered hours pass.
    @Test func nextIsGatedByTheIssuesTheStepOwns() {
        let model = makeModel()
        let open = model.steps.map { model.allowsNext(from: $0) }
        #expect(open == [true, false, false, false, false, true, true])
        #expect(model.blockingMessage(on: .sports) == AppBranding.Coaches.Become.message(for: .typesMissing))
        #expect(model.blockingMessage(on: .place) == AppBranding.Coaches.Become.message(for: .coordinateMissing))

        model.editor.draft.toggle(.tennis)

        #expect(model.allowsNext(from: .sports) && model.blockingMessage(on: .sports) == nil)
        #expect(!model.allowsNext(from: .about), "the headline is the next page's")
        #expect(model.blockingMessage(on: .hours) == nil && model.blockingMessage(on: .intro) == nil)
    }

    /// The first page says how coaching works and asks nothing: Next is on at once, and a caller who cancels
    /// there, or comes back to it without having typed, has no draft to be asked about.
    @Test func theFirstPageAsksNothingAndLeavesNoDraftToDiscard() async {
        location.result = AppConfig.Location.mockCenter
        let model = makeModel()
        await model.prepare()
        model.noteDraftChanged()
        #expect(model.allowsNext(from: .intro) && !model.isDirty)

        model.advance(from: .intro)
        #expect(model.path == [.sports])
        model.pop(to: .intro)
        model.noteDraftChanged()

        #expect(model.path.isEmpty && !model.isDirty, "the first step is the stack's root, never a path entry")
    }

    /// Only the page on top advances, so a double-tapped Next pushes once; a refused one is logged by its issue.
    @Test func advancePushesOnlyFromThePageOnTopAndLogsARefusedNext() {
        let model = makeModel()
        model.advance(from: .intro)

        model.advance(from: .sports)
        #expect(model.path == [.sports])
        #expect(harness.logger.count(in: .coaches, at: .debug, mentioning: "refused Next", "typesMissing") == 1)

        model.editor.draft.toggle(.tennis)
        model.advance(from: .sports)
        model.advance(from: .sports)
        model.advance(from: .offers)
        #expect(model.path == [.sports, .about], "a tap from a page that is not on top pushes nothing")
        #expect(harness.logger.count(in: .coaches, at: .debug, mentioning: "refused Next") == 1)

        model.path.append(.offer(id: nil))
        model.advance(from: .about)
        #expect(model.path == [.sports, .about, .offer(id: nil)], "a page pushed over a step holds its Next")
    }

    @Test func theWalkReachesTheLastLookAndPopsBackToAnyStep() {
        let model = makeModel()
        model.editor.draft = .fixture()

        for step in model.steps.dropLast() { model.advance(from: step) }
        #expect(model.path == [.sports, .about, .offers, .place, .hours, .preview], "the hours lead on to the look")
        model.advance(from: .preview)
        #expect(model.path.count == 6, "the last page has no Next to push")

        model.pop(to: .map)
        model.pop(to: .done)
        #expect(model.path.count == 6, "only a step of the walk can be popped to")
        model.pop(to: .offers)
        #expect(model.path == [.sports, .about, .offers], "as the look's chips lead back")
        model.pop(to: .intro)
        #expect(model.path.isEmpty)
    }

    /// An issue that aged on an earlier page holds the submit; the last page's hint names the page to go back to.
    @Test func anIssueOnAnEarlierPageBlocksTheSubmitAndNamesItsStep() {
        let model = makeFilledModel()
        #expect(model.canSubmit && model.blockedEarlierStep(before: .preview) == nil)

        model.editor.draft.headline = " "
        model.editor.draft.area.pickSpot(nil)

        #expect(!model.canSubmit && model.blockedEarlierStep(before: .preview) == .about, "the earliest one")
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

        model.editor.draft.area.pickSpot(AppConfig.Location.mockCenter)
        model.noteDraftChanged()

        #expect(model.isDirty)
    }

    /// The place page asks for the area alone: a spot the flow proposed holds Next until the coach chooses one,
    /// and a coach who names no venue walks on and is sent without one, as the last look draws them.
    @Test func thePlacePageAsksForTheAreaAndTheFlowEndsWithoutAVenue() async throws {
        let model = makeFilledModel()
        model.editor.draft.venueName = ""
        model.editor.draft.area = CoachAreaDraft()
        model.editor.draft.area.coordinate = AppConfig.Location.mockCenter
        #expect(!model.allowsNext(from: .place) && !model.canSubmit)
        #expect(model.blockingMessage(on: .place) == AppBranding.Events.Create.placeNotChosen)

        model.editor.draft.pickArea(PlaceSuggestion(title: "Wrzeszcz", subtitle: nil, coordinate: AppConfig.Location.mockCenter))
        let look = try #require(model.preview(at: .now))
        #expect(model.allowsNext(from: .place) && model.canSubmit && look.venue == nil && look.meetingPoint == nil)

        await model.submit()
        let sent = try #require(harness.ownCoach.savedDrafts.first)
        #expect(model.isDone && sent.trimmedVenueName == nil && model.storedCoach?.venueName == nil)
        #expect(model.storedCoach?.coordinate == Coordinate(latitude: 52.52, longitude: 13.41),
                "the area is what the coach is found by, kept coarse")
    }

    @Test func closingWithoutACoachLogsAbandonedOnce() {
        let model = makeModel()

        model.noteClosed()
        model.noteClosed()

        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "wizard abandoned") == 1)
    }

    /// Every rule a draft can break shows on a page of the walk with a line to say so, and a draft names its
    /// issues in the order the pages ask.
    @Test func everyIssueHasAStepOfTheWalkAndAMessage() {
        for issue in CoachDraft.Issue.allCases {
            #expect(CoachWizardStep.walk(photos: false).contains(CoachWizardStep.owning(issue)), "\(issue)")
            #expect(!AppBranding.Coaches.Become.message(for: issue).isEmpty, "\(issue)")
        }
        let owners = CoachDraft(timeZone: .gmt).issues.map(CoachWizardStep.owning)
        #expect(owners == [.sports, .about, .offers, .place])
    }

    /// A width change makes the flow's pages again from the path, so what is typed on a pushed editor is the
    /// model's while that entry stands on the path, and goes when the editor leaves it.
    @Test func whatIsTypedOnAPushedEditorOutlivesItsPageAndGoesWithItsEntry() {
        let model = makeModel()
        model.editor.draft = .fixture()
        let offerPage = CoachWizardStep.offer(id: nil)
        var offer = model.editor.offerDraft(id: nil)
        offer.name = "Doubles clinic"

        model.keep(offer, on: offerPage)
        #expect(model.typedOffer(on: offerPage) == nil, "nothing is kept for a page that is not on the path")

        model.path = [.sports, .about, .offers, offerPage]
        model.keep(offer, on: offerPage)
        #expect(model.typedOffer(on: offerPage) == offer, "a page made again starts from what was typed")

        model.path.removeLast()
        #expect(model.typedOffer(on: offerPage) == nil, "backed out of, the next new offer starts empty")

        let rulePage = CoachWizardStep.rule(index: 0)
        var rule = model.editor.ruleDraft(at: 0)
        rule.toggle(day: 7)
        model.path = [.sports, .about, .offers, .place, .hours, rulePage]
        model.keep(rule, on: rulePage)
        #expect(model.typedRule(on: rulePage) == rule)

        model.pop(to: .hours)
        #expect(model.typedRule(on: rulePage) == nil, "and so does a rule's editor")
    }
}
