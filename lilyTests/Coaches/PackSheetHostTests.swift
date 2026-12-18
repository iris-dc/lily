import Foundation
import Testing
@testable import lily

/// "Get a pack" on its host above the Coaches stack: raised for a pack and closed unsent, what it says once the
/// request went through, when the caller is led on under it, and what Done, a swipe and a screen shown under
/// it then are.
@MainActor
struct PackSheetHostTests {
    private let harness = PlayerPackHarness()
    private var sheet: PackRequestSheetHost { harness.sheet }
    private var logger: SpyLogger { harness.logger }

    /// A sheet whose request went through, saying so; the request's id.
    private func makeSent() async throws -> String {
        let viewModel = harness.makeRaisedRequest()
        await viewModel.submit()
        let sent = try #require(viewModel.sent)
        #expect(sheet.sent == sent && sheet.presented === viewModel)
        return sent.id
    }

    /// The tap on a pack's row raises the sheet for it; one sheet stands at a time. Cancel or a swipe takes
    /// it down and leads nowhere, and the next pack is asked for on a sheet raised again.
    @Test func aFormClosedUnsentLeadsNowhere() async {
        let viewModel = harness.makeRaisedRequest()
        #expect(sheet.presented === viewModel && sheet.sent == nil)
        #expect(!sheet.raise(harness.makeRequestViewModel()) && sheet.presented === viewModel, "one sheet at a time")

        sheet.dismissed()
        sheet.sheetGone()
        await drain()
        #expect(sheet.presented == nil && harness.ledOn.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)

        let next = harness.makeRaisedRequest(pack: .fixture(sessions: 10, euros: 400))
        #expect(sheet.presented === next)
    }

    /// The request went through: the sheet says so, and is given the time to stand saying it before anything
    /// under it moves. Then the caller is led on under it, once, and the sheet stays.
    @Test func aRequestThatWentThroughLeadsOnUnderItsSheetOnceItSaysSo() async throws {
        let id = try await makeSent()
        await settle { !harness.growth.held.isEmpty }
        #expect(harness.growth.held == [.seconds(DesignTokens.Duration.requestSheetGrowth)])
        #expect(harness.ledOnUnderSheet.values.isEmpty && harness.ledOn.values.isEmpty, "the page is still fading in")

        await harness.letTheSheetStandWhole()

        #expect(harness.ledOnUnderSheet.values == [.pack(id: id)] && harness.ledOn.values.isEmpty)
        #expect(sheet.presented != nil && sheet.sent != nil, "the sheet stands over where the caller was led on to")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Leading on under the sheet of pack request \(id)") == 1)
    }

    /// Done after that is the sheet's leaving and nothing else; what the sheet says stays on it until it has
    /// gone from the screen.
    @Test func doneIsThenTheSheetsLeavingAlone() async throws {
        let id = try await makeSent()
        await harness.letTheSheetStandWhole()

        sheet.finish()
        sheet.finish()
        #expect(sheet.presented == nil && sheet.sent != nil, "the sheet leaves, still saying what it said")
        sheet.sheetGone()
        await drain()

        #expect(sheet.sent != nil && harness.ledOnUnderSheet.values.count == 1 && harness.ledOn.values.isEmpty)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "sent page of pack request \(id) closed") == 1)
        #expect(!logger.hasLine(in: .coaches, mentioning: "has gone; leading on"))
    }

    /// Done tapped before the sent page stood leads on first, under the sheet, which goes a frame later,
    /// and the wait is over.
    @Test func doneBeforeTheSentPageStoodLeadsOnFirstAndClosesAFrameLater() async throws {
        let id = try await makeSent()
        await settle { !harness.growth.held.isEmpty }

        sheet.finish()
        await settle { !harness.frames.held.isEmpty }
        #expect(harness.ledOnUnderSheet.values == [.pack(id: id)] && sheet.presented != nil)

        harness.frames.release()
        await drain()
        #expect(sheet.presented == nil && sheet.sent != nil)
        await settle { harness.growth.held.isEmpty }
        sheet.sheetGone()
        await drain()
        #expect(harness.ledOnUnderSheet.values.count == 1 && harness.ledOn.values.isEmpty)
    }

    /// A swipe that takes the sent page down before it stood: the caller is led on once the sheet has gone,
    /// and not within the call that says so, which the system may make in the update that took it down.
    @Test func aSwipeBeforeTheSentPageStoodLeadsOnOnceTheSheetHasGone() async throws {
        let id = try await makeSent()

        sheet.dismissed()
        await drain()
        #expect(sheet.presented == nil && harness.ledOn.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)

        sheet.sheetGone()
        #expect(harness.ledOn.values.isEmpty, "not within the update that took the sheet down")
        await drain()
        #expect(harness.ledOn.values == [.pack(id: id)] && harness.ledOnUnderSheet.values.isEmpty)
        sheet.sheetGone()
        await drain()
        #expect(harness.ledOn.values.count == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "sheet of pack request \(id) has gone") == 1)
    }

    /// A swipe after the caller was led on is the sheet's leaving alone, as Done is.
    @Test func aSwipeAfterTheCallerWasLedOnLeadsNowhereElse() async throws {
        _ = try await makeSent()
        await harness.letTheSheetStandWhole()

        sheet.dismissed()
        sheet.sheetGone()
        await drain()

        #expect(sheet.presented == nil && harness.ledOnUnderSheet.values.count == 1 && harness.ledOn.values.isEmpty)
    }

    /// A screen shown under the sheet (a notice's page) takes it down as it takes the shell's sheets down: a
    /// form, and a sent page, which then leads nowhere, led on or not: the caller goes where that screen is.
    @Test func aScreenShownUnderTheSheetLowersIt() async throws {
        _ = harness.makeRaisedRequest()
        sheet.yield()
        sheet.sheetGone()
        #expect(sheet.presented == nil)

        _ = try await makeSent()
        sheet.yield()
        sheet.sheetGone()
        await drain()
        await settle { harness.growth.held.isEmpty }
        #expect(sheet.presented == nil && harness.ledOn.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "lowered for a screen shown under it") == 2)

        sheet.yield()
        #expect(logger.count(in: .coaches, at: .info, mentioning: "lowered for a screen shown under it") == 2, "no sheet")
    }

    /// The next pack, asked for once the first sheet has gone, stands on the same host: a form again, and led
    /// on under its own sheet in its turn.
    @Test func aSecondRequestStandsOnTheSameSheet() async throws {
        _ = try await makeSent()
        await harness.letTheSheetStandWhole()
        sheet.finish()
        sheet.sheetGone()

        let second = harness.makeRaisedRequest(pack: .fixture(sessions: 10, euros: 400))
        #expect(sheet.presented === second && sheet.sent == nil, "a form, not the page that said the first was sent")
        await second.submit()
        await harness.letTheSheetStandWhole()

        #expect(harness.ledOnUnderSheet.values.count == 2 && harness.ledOn.values.isEmpty)
    }

    /// The request is out when a notice is tapped: the sheet yields, and the answer that comes after moves
    /// nobody from the screen they asked for. The pack waits in the caller's packs all the same.
    @Test func aRequestAnsweredAfterItsSheetYieldedLeadsNowhere() async throws {
        let viewModel = harness.makeRaisedRequest()
        harness.held.requestHold.isEnabled = true
        let submit = Task { await viewModel.submit() }
        await settle { harness.held.requestHold.isHolding }

        sheet.yield()
        sheet.sheetGone()
        harness.held.requestHold.release()
        await submit.value
        await drain()

        let id = try #require(viewModel.sent?.id)
        #expect(harness.store.pack(id: id)?.status == .pending && harness.presentedError == nil)
        #expect(harness.ledOn.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty && sheet.sent == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "pack request \(id) had yielded to another screen") == 1)
    }

    /// The page of the coach the pack is asked of closes itself, the coach gone: a form goes with it, another
    /// coach's page takes nothing down, and a sheet that says the request was sent stays to lead on.
    @Test func aFormGoesDownWithItsCoachsPage() async throws {
        let viewModel = harness.makeRaisedRequest()
        sheet.takeDown(goneCoach: "coach-2")
        #expect(sheet.presented === viewModel)
        sheet.takeDown(goneCoach: harness.coach.id)
        sheet.sheetGone()
        await drain()
        #expect(sheet.presented == nil && harness.ledOn.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)

        _ = try await makeSent()
        sheet.takeDown(goneCoach: harness.coach.id)
        #expect(sheet.presented != nil && sheet.sent != nil)
    }

    /// The session ended under the sheet: it goes, with what it said and what it owed.
    @Test func theSheetGoesWithTheSession() async throws {
        _ = try await makeSent()

        sheet.sessionDidEnd()
        sheet.sheetGone()
        await drain()
        await settle { harness.growth.held.isEmpty }

        #expect(sheet.presented == nil && sheet.sent == nil)
        #expect(harness.ledOn.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)
    }

    /// A form that yields with nothing out is owed no answer: the host keeps nothing of it.
    @Test func aFormThatYieldsWithNothingOutIsLetGo() async {
        weak var form: PackRequestViewModel?
        do {
            let viewModel = harness.makeRaisedRequest()
            form = viewModel
            sheet.yield()
            sheet.sheetGone()
            #expect(sheet.presented == nil && !viewModel.isRequesting)
        }
        await drain()
        #expect(form == nil, "nothing keeps the model of a request that was never sent")
    }
}
