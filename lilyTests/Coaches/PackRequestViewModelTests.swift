import Foundation
import Testing
@testable import lily

/// "Get a pack": what the sheet sends, what each outcome does to it, that a repeat never asks for a second pack,
/// and that a request that went through is told to the sheet it stands on.
@MainActor
struct PackRequestViewModelTests {
    private typealias Harness = PlayerPackHarness

    private let harness = Harness()
    private var packs: FakePackRepository { harness.packs }

    /// The request asks for the pack as the offer lists it. With the pack in hand the caller's packs hold it and
    /// the sheet stays to say it was sent: nobody is led anywhere by the answer itself.
    @Test func aRequestThatLandsSaysSoOnItsSheet() async throws {
        let ten = OfferPack.fixture(sessions: 10, euros: 400)
        let viewModel = harness.makeRaisedRequest(pack: ten)
        let id = viewModel.request.clientPackId
        #expect(viewModel.canSubmit && viewModel.sent == nil)
        #expect(viewModel.pack == ten && viewModel.savingText == Harness.lesson.savingPercentText(with: ten))

        await viewModel.submit()

        let asked = try #require(packs.requests.first)
        #expect(packs.requests.count == 1 && asked.coachID == "coach-1" && asked.offer == Harness.lesson && asked.pack == ten)
        let sent = try #require(viewModel.sent)
        #expect(sent.id == id && sent.status == .pending && sent.sessions == 10 && !viewModel.isRequesting)
        #expect(harness.store.pack(id: sent.id) == sent && harness.presentedError == nil && !viewModel.canSubmit)
        #expect(harness.sheet.sent == sent && harness.sheet.presented === viewModel, "the sheet says so, still up")
        #expect(harness.ledOn.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack request \(sent.id) went through") == 1)
    }

    /// A refusal was reported by the writer and leaves the sheet as it is; the next try goes out under the
    /// same id.
    @Test func aRefusalKeepsTheSheetAndTheNextTryKeepsTheClientId() async {
        let viewModel = harness.makeRaisedRequest()
        let id = viewModel.request.clientPackId
        packs.writeError = AppError.tooManyPackRequests

        await viewModel.submit()
        #expect(viewModel.sent == nil && viewModel.canSubmit && harness.presentedError == .tooManyPackRequests)
        #expect(harness.sheet.presented === viewModel && harness.sheet.sent == nil && !viewModel.isRequesting)

        packs.writeError = nil
        await viewModel.submit()
        #expect(viewModel.sent?.id == id && viewModel.request.clientPackId == id)
        #expect(packs.requests.count == 2 && packs.requests.allSatisfy { $0.clientPackId == id })
    }

    /// The day's requests are used up: the refusal is reported as a product state, the sheet stays for a later
    /// try, and nothing landed or went stale.
    @Test func aRequestOverTheDaysCapIsReportedAndKeepsTheSheet() async {
        let viewModel = harness.makeRequestViewModel()
        packs.writeError = AppError.rateLimited(retryAfter: 5400)

        await viewModel.submit()

        #expect(harness.presentedError == .rateLimited(retryAfter: 5400) && viewModel.sent == nil && viewModel.canSubmit)
        #expect(packs.stored.isEmpty && harness.changes.version == 0 && harness.ledOn.values.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "Create failed for pack") == 1)
    }

    /// The backend stored the request and its answer never arrived: the writer finds the pack under the id the
    /// sheet kept, so the sheet says it was sent and nothing is asked twice.
    @Test func aRequestWhoseAnswerWasLostIsFoundUnderTheIdTheSheetKept() async {
        let viewModel = harness.makeRequestViewModel()
        let id = viewModel.request.clientPackId
        packs.lostAnswerError = AppError.network

        await viewModel.submit()

        #expect(viewModel.sent?.id == id && viewModel.sent?.status == .pending)
        #expect(packs.requests.count == 1 && packs.lookups == ["coach-1/\(id)"] && harness.presentedError == nil)
    }

    /// The button is tapped again while the request is out: nothing more is sent.
    @Test func aSecondTapWhileTheRequestIsOutIsDropped() async {
        let viewModel = harness.makeRequestViewModel()
        harness.held.requestHold.isEnabled = true
        let first = Task { await viewModel.submit() }
        await settle { harness.held.requestHold.isHolding }
        #expect(viewModel.isRequesting && !viewModel.canSubmit)

        await viewModel.submit()
        #expect(packs.requests.count == 1)

        harness.held.requestHold.release()
        await first.value
        #expect(viewModel.sent != nil && !viewModel.isRequesting && packs.requests.count == 1)
    }

    /// The coach changed the offer's packs: the refusal is reported and the lists are told, so the page behind
    /// reads the coach again; the coach as then read no longer lists the pack, which closes the sheet. What
    /// another coach's page reads says nothing of this one.
    @Test func anOfferThatChangedClosesTheSheetOnceTheCoachIsReadAgain() async {
        let viewModel = harness.makeRaisedRequest()
        packs.writeError = AppError.offerChanged

        await viewModel.submit()

        #expect(viewModel.sent == nil && harness.presentedError == .offerChanged)
        #expect(harness.changes.version == 1, "the coach's page reads the coach again on the change")
        #expect(!viewModel.isOutdated(by: harness.coach) && !viewModel.isOutdated(by: nil), "the offer as it was is no reason")
        let relisted = Coach.fixture(offers: [.fixture(packs: [.fixture(euros: 200)])])
        let withoutPacks = Coach.fixture(offers: [.fixture()])
        let withoutOffer = Coach.fixture(offers: [.fixture(id: "0c0ac4e5-0000-4000-8000-000000000009")])
        #expect(viewModel.isOutdated(by: relisted) && viewModel.isOutdated(by: withoutPacks))
        #expect(viewModel.isOutdated(by: withoutOffer), "an offer the coach took off lists nothing")
        #expect(viewModel.isOutdated(by: Coach.fixture(offers: [Harness.lesson], listed: false)), "nor of a coach who paused")
        let retimed = Coach.fixture(offers: [.fixture(minutes: 90, packs: Harness.lesson.packs)])
        #expect(viewModel.isOutdated(by: retimed), "the same pack for sessions of another length is no longer this one")
        #expect(!viewModel.isOutdated(by: Coach.fixture(id: "coach-2", offers: [.fixture()])), "another coach's page")

        harness.sheet.takeDown(outdatedBy: harness.coach)
        harness.sheet.takeDown(outdatedBy: Coach.fixture(id: "coach-2", offers: [.fixture()]))
        #expect(harness.sheet.presented === viewModel, "the sheet stays while its pack is offered")
        harness.sheet.takeDown(outdatedBy: withoutPacks)
        harness.sheet.sheetGone()
        await drain()
        #expect(harness.sheet.presented == nil, "and goes down once it is not")
        #expect(harness.ledOn.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty, "a request still to send leads nowhere")
    }

    /// A request that went through has said so: nothing read later closes its sheet.
    @Test func nothingReadLaterClosesTheSheetOfARequestThatWentThrough() async {
        let viewModel = harness.makeRaisedRequest()
        await viewModel.submit()

        let withoutPacks = Coach.fixture(offers: [.fixture()])
        #expect(viewModel.sent != nil && !viewModel.isOutdated(by: withoutPacks))
        harness.sheet.takeDown(outdatedBy: withoutPacks)
        #expect(harness.sheet.presented === viewModel && harness.sheet.sent != nil)
    }

    /// The sheet closed under a request that was still out (the page behind found the pack gone): when the
    /// request lands after all there is no sheet to say it on, and the caller is led on at once, and once.
    @Test func aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce() async {
        let viewModel = harness.makeRaisedRequest()
        harness.held.requestHold.isEnabled = true
        let submit = Task { await viewModel.submit() }
        await settle { harness.held.requestHold.isHolding }

        harness.sheet.takeDown(outdatedBy: Coach.fixture(offers: [.fixture()]))
        harness.sheet.sheetGone()
        #expect(harness.sheet.presented == nil && harness.ledOn.values.isEmpty)
        harness.held.requestHold.release()
        await submit.value
        harness.sheet.sheetGone()
        await drain()

        let id = viewModel.request.clientPackId
        #expect(viewModel.sent?.id == id && harness.sheet.sent == nil, "no sheet says it")
        #expect(harness.ledOn.values.count == 1 && harness.ledOnUnderSheet.values.isEmpty)
        let line = "sheet of pack request \(id) was down when it went through"
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: line) == 1)
    }
}
