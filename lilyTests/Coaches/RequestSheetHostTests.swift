import Foundation
import Testing
@testable import lily

/// The sheet of a session request on its host above the Coaches stack: raised for a request and closed
/// unsent, what it says once the request went through, when the caller is led on under it, and what Done, a
/// swipe and a screen shown under it then are.
@MainActor
struct RequestSheetHostTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var sheet: SessionRequestSheetHost { harness.sheet }

    /// The view model on the loaded week with `start` chosen and its request open.
    private func makeRequesting(_ start: Date? = nil) async -> CoachScheduleViewModel {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(start ?? Harness.tuesdayAtFour)
        viewModel.beginRequest()
        return viewModel
    }

    /// A page whose request went through, its sheet saying so; the request's id.
    private func makeSent(_ start: Date? = nil) async throws -> String {
        let viewModel = await makeRequesting(start)
        let id = try #require(viewModel.request?.clientBookingId)
        await viewModel.submitRequest()
        #expect(sheet.sent?.booking.id == id && sheet.presented?.id == id)
        return id
    }

    /// Continue raises the sheet for the page's request. Cancel or a swipe takes it down and tells the page,
    /// which keeps the request for the next Continue; nobody is led anywhere.
    @Test func aFormClosedUnsentIsToldToItsPage() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        #expect(sheet.presented?.id == id && sheet.presented?.form === viewModel && sheet.sent == nil)

        sheet.dismissed()
        sheet.sheetGone()
        await drain()
        #expect(sheet.presented == nil && viewModel.request == nil)
        #expect(harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)

        viewModel.beginRequest()
        #expect(sheet.presented?.id == id, "the same request, on a sheet raised again")
    }

    /// The request went through: the sheet says so, and waits to stand whole before anything under it moves.
    /// Then the caller is led on under it, once, and the sheet stays.
    @Test func aRequestThatWentThroughLeadsOnUnderItsSheetOnceItStandsWhole() async throws {
        let id = try await makeSent()
        await settle { !harness.growth.held.isEmpty }
        #expect(harness.growth.held == [.seconds(DesignTokens.Duration.requestSheetGrowth)])
        #expect(harness.ledOnUnderSheet.values.isEmpty && harness.booked.values.isEmpty, "the sheet is still growing")

        await harness.letTheSheetStandWhole()

        #expect(harness.ledOnUnderSheet.values == [.session(id: id)] && harness.booked.values.isEmpty)
        #expect(sheet.presented?.id == id && sheet.sent != nil, "the sheet stands over where the caller was led on to")
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Leading on under the sheet of request \(id)") == 1)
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

        #expect(sheet.sent != nil, "to the end: the system may say it has gone while a strip of it is on screen")
        #expect(harness.ledOnUnderSheet.values.count == 1 && harness.booked.values.isEmpty)
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .info, mentioning: "sent page of request \(id) closed") == 1)
        #expect(!logger.hasLine(in: .coaches, mentioning: "has gone; leading on"))
    }

    /// Done tapped before the sheet stood whole leads on first, under the sheet, which goes a frame later:
    /// the stack is never replaced in the update that clears the sheet's item. A second tap in that frame
    /// is dropped, and the wait for the sheet to stand whole is over.
    @Test func doneBeforeTheSheetStoodWholeLeadsOnFirstAndClosesAFrameLater() async throws {
        let id = try await makeSent()
        await settle { !harness.growth.held.isEmpty }

        sheet.finish()
        await settle { !harness.frames.held.isEmpty }
        #expect(harness.ledOnUnderSheet.values == [.session(id: id)], "the landing is made at the tap")
        #expect(sheet.presented?.id == id, "with the sheet still up over it")
        sheet.finish()
        #expect(harness.frames.held.count == 1 && harness.ledOnUnderSheet.values.count == 1)

        harness.frames.release()
        await drain()
        #expect(sheet.presented == nil && sheet.sent != nil, "then the sheet goes")
        await settle { harness.growth.held.isEmpty }
        sheet.sheetGone()
        await drain()
        #expect(harness.ledOnUnderSheet.values.count == 1 && harness.booked.values.isEmpty)
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Leading on under the sheet of request \(id)") == 1)
    }

    /// A swipe that ends the sent page before the sheet stood whole: the caller is led on once the sheet has
    /// gone, and not within the call that says so, which the system may make in the update that took it down.
    @Test func aSwipeBeforeTheSheetStoodWholeLeadsOnOnceItHasGone() async throws {
        let id = try await makeSent()

        sheet.dismissed()
        await drain()
        #expect(sheet.presented == nil && harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)

        sheet.sheetGone()
        #expect(harness.booked.values.isEmpty, "not within the update that took the sheet down")
        await drain()
        #expect(harness.booked.values == [.session(id: id)] && harness.ledOnUnderSheet.values.isEmpty)
        sheet.sheetGone()
        await drain()
        #expect(harness.booked.values.count == 1)
        #expect(harness.coaching.logger.count(in: .coaches, at: .info, mentioning: "sheet of request \(id) has gone") == 1)
    }

    /// A swipe after the caller was led on is the sheet's leaving alone, as Done is.
    @Test func aSwipeAfterTheCallerWasLedOnLeadsNowhereElse() async throws {
        _ = try await makeSent()
        await harness.letTheSheetStandWhole()

        sheet.dismissed()
        sheet.sheetGone()
        await drain()

        #expect(sheet.presented == nil)
        #expect(harness.ledOnUnderSheet.values.count == 1 && harness.booked.values.isEmpty)
    }

    /// A screen shown under the sheet (a notice's page) takes it down as it takes the shell's sheets down. A
    /// form is told to its page; a sent page leads nowhere, led on or not: the caller goes where that screen is.
    @Test func aScreenShownUnderTheSheetLowersIt() async throws {
        let viewModel = await makeRequesting()
        let kept = try #require(viewModel.request?.clientBookingId)
        sheet.yield()
        #expect(sheet.presented == nil && viewModel.request == nil)
        sheet.sheetGone()
        viewModel.beginRequest()
        #expect(sheet.presented?.id == kept, "the form's request is kept for the next Continue")

        await viewModel.submitRequest()
        sheet.yield()
        sheet.sheetGone()
        await drain()
        await settle { harness.growth.held.isEmpty }
        #expect(sheet.presented == nil)
        #expect(harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .info, mentioning: "lowered for a screen shown under it") == 2)

        sheet.yield()
        #expect(logger.count(in: .coaches, at: .info, mentioning: "lowered for a screen shown under it") == 2, "no sheet")
    }

    /// The next request, made on another page once the first sheet has gone, stands on the same host: a form
    /// again, and led on under its own sheet in its turn.
    @Test func aSecondRequestStandsOnTheSameSheet() async throws {
        let first = try await makeSent()
        await harness.letTheSheetStandWhole()
        sheet.finish()
        sheet.sheetGone()

        let viewModel = await makeRequesting(Harness.saturdayAtNine)
        let second = try #require(viewModel.request?.clientBookingId)
        #expect(sheet.presented?.id == second && sheet.sent == nil, "a form, not the page that said the first was sent")
        await viewModel.submitRequest()
        await harness.letTheSheetStandWhole()

        #expect(harness.ledOnUnderSheet.values.count == 2 && harness.booked.values.isEmpty)
        let logger = harness.coaching.logger
        for id in [first, second] {
            #expect(logger.count(in: .coaches, at: .info, mentioning: "Leading on under the sheet of request \(id)") == 1)
        }
    }

    /// The session ended under the sheet: it goes, with what it said and what it owed.
    @Test func theSheetGoesWithTheSession() async throws {
        _ = try await makeSent()

        sheet.sessionDidEnd()
        sheet.sheetGone()
        await drain()
        await settle { harness.growth.held.isEmpty }

        #expect(sheet.presented == nil && sheet.sent == nil)
        #expect(harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)
    }
}
