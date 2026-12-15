import Foundation
import Testing
import UIKit
@testable import lily

/// The app's share stage on a real window (`ShareStageStand`), presenting plain controllers where the app
/// presents the system's sheet: where a sheet goes up, that there is one at a time, and that an ask which meets a
/// presentation on its way in or out is shown once that has ended and answered once. The transitions are UIKit's
/// own and run in real time, one test at a time.
@Suite(.serialized)
@MainActor
struct WindowShareStageTests {
    private let stand = ShareStageStand()
    private let stage: WindowShareStage

    init() {
        stage = stand.makeStage()
    }

    private func makeLink() throws -> URL {
        try #require(URL(string: "https://iskra.red/coach/coach-1"))
    }

    /// The app holds UIKit's animations off until its first frame is out (`LaunchAnimations`): a presentation
    /// asked for before that is not on its way, it is there at once. Waited for, never switched from here.
    private func animationsAreOn() async {
        await settleOnScreen { UIView.areAnimationsEnabled }
    }

    /// A controller the window's root presents, standing still.
    private func presentCover() async -> UIViewController {
        await animationsAreOn()
        let cover = UIViewController()
        stand.root.present(cover, animated: false)
        await settleOnScreen { stand.isStill }
        return cover
    }

    @Test func theAppPresentsTheSystemsShare() throws {
        defer { stand.close() }
        let sheet = WindowShareStage.activitySheet(for: try makeLink())

        #expect(sheet is UIActivityViewController)
    }

    /// Over a sheet as over a page: the sheet goes up from whatever is on top.
    @Test func anAskPresentsFromTheTopOfWhatTheWindowPresents() async throws {
        defer { stand.close() }
        let cover = await presentCover()

        stand.ask(stage, for: try makeLink())
        await settleOnScreen { !stand.answers.isEmpty }

        #expect(stand.answers == [true] && stand.sheets.count == 1)
        #expect(stand.sheets.first?.presentingViewController === cover, "over the sheet that was up, not under it")
    }

    /// A sheet still rising (the QR sheet, tapped at once): the ask waits for it, goes up over it and is
    /// answered once.
    @Test func anAskMadeWhileASheetRisesGoesUpOverItWithOneAnswer() async throws {
        defer { stand.close() }
        await animationsAreOn()
        let rising = UIViewController()
        stand.root.present(rising, animated: true)

        stand.ask(stage, for: try makeLink())
        #expect(stand.answers.isEmpty && stand.sheets.isEmpty, "nothing goes up while the other is on its way in")
        await settleOnScreen { !stand.answers.isEmpty }
        await settleOnScreen { stand.isStill }

        #expect(stand.answers == [true] && stand.sheets.count == 1, "one ask, one sheet, one answer")
        #expect(stand.sheets.first?.presentingViewController === rising)
    }

    /// A second tap before the sheet covered the control, and one after: the sheet that is up answers both.
    @Test func aSecondAskWhileOneIsUpPresentsNoSecondSheet() async throws {
        defer { stand.close() }
        await animationsAreOn()
        let link = try makeLink()

        stand.ask(stage, for: link)
        stand.ask(stage, for: link)
        await settleOnScreen { stand.answers.count == 2 }
        await settleOnScreen { stand.isStill }
        stand.ask(stage, for: link)

        #expect(stand.answers == [true, true, true])
        #expect(stand.sheets.count == 1 && stand.root.presentedViewController === stand.sheets.first)
    }

    /// The system's sheet swiped down and Share tapped again while it slides out: UIKit takes no sheet then, so
    /// the ask waits for the one leaving, goes up once it has gone and is answered once, with what became of it.
    @Test func anAskMadeWhileASheetLeavesEndsWithTheSheetUpAndOneAnswer() async throws {
        defer { stand.close() }
        let leaving = await presentCover()

        leaving.dismiss(animated: true)
        stand.ask(stage, for: try makeLink())
        #expect(stand.answers.isEmpty && stand.sheets.isEmpty, "nothing goes up while the other is on its way out")
        await settleOnScreen { !stand.answers.isEmpty }
        await settleOnScreen { stand.isStill }

        #expect(stand.answers == [true], "one ask, one answer")
        #expect(stand.sheets.count == 1 && stand.root.presentedViewController === stand.sheets.first)
        #expect(leaving.presentingViewController == nil && stand.sheets.first?.isBeingDismissed == false)
    }

    /// One sheet leaves and another rises right behind it: the ask ends with its sheet on top of whatever went
    /// up meanwhile, answered once.
    @Test func aPresentationThatFollowsTheOneWaitedForIsWaitedForToo() async throws {
        defer { stand.close() }
        let leaving = await presentCover()
        let next = UIViewController()

        leaving.dismiss(animated: true) { [stand] in stand.root.present(next, animated: true) }
        stand.ask(stage, for: try makeLink())
        await settleOnScreen { !stand.answers.isEmpty }
        await settleOnScreen { stand.isStill }

        #expect(stand.answers == [true] && stand.sheets.count == 1)
        #expect(stand.top === stand.sheets.first, "the sheet is on top and stays")
    }

    /// The control that asked is gone (its sheet closed, its view never marked): the sheet still goes up, in the
    /// window in front, and where it is a popover it stands in the middle with no arrow.
    @Test func anAnchorInNoWindowStillPresentsInTheWindowInFront() async throws {
        defer { stand.close() }
        let stray = UIView()
        let anchor = ShareAnchor()
        anchor.view = stray
        stand.sheetStyle = .popover

        stand.ask(stage, for: try makeLink(), from: anchor)
        await settleOnScreen { !stand.answers.isEmpty }

        let popover = stand.sheets.first?.popoverPresentationController
        #expect(stand.answers == [true] && stand.root.presentedViewController === stand.sheets.first)
        #expect(popover?.sourceView === stand.root.view && popover?.permittedArrowDirections.isEmpty == true)
    }

    /// A control on screen is asked in its own window, whichever is in front, and is what a popover points at.
    @Test func anAnchorOnScreenIsWhereThePopoverPoints() async throws {
        defer { stand.close() }
        let mark = UIView(frame: CGRect(x: 20, y: 40, width: 44, height: 44))
        stand.root.view.addSubview(mark)
        let anchor = ShareAnchor()
        anchor.view = mark
        stand.sheetStyle = .popover
        stand.hasFrontWindow = false

        stand.ask(stage, for: try makeLink(), from: anchor)
        await settleOnScreen { !stand.answers.isEmpty }

        let popover = stand.sheets.first?.popoverPresentationController
        #expect(stand.answers == [true] && stand.root.presentedViewController === stand.sheets.first)
        #expect(popover?.sourceView === mark && popover?.sourceRect == mark.bounds)
    }

    /// The presenter over the real stage: an ask that waited and went up is no fault.
    @Test func anAskThatWaitedAndWentUpIsNoFault() async throws {
        defer { stand.close() }
        let logger = SpyLogger()
        let presenter = SharePresenter(stage: stage, logger: logger)
        let leaving = await presentCover()

        leaving.dismiss(animated: true)
        presenter.share(ShareRequest(link: try makeLink(), subject: "the page of coach coach-1"), from: ShareAnchor())
        await settleOnScreen { stand.sheets.count == 1 && stand.isStill }

        #expect(stand.root.presentedViewController === stand.sheets.first)
        #expect(logger.count(in: .ui, at: .info, mentioning: "share asked") == 1 && logger.count(in: .ui, at: .error) == 0)
    }

    /// With no window to stand on the ask ends unshown: answered no, once, and that is the fault the log names.
    @Test func anAskWithNoWindowToStandOnEndsUnshownAndIsTheFault() throws {
        defer { stand.close() }
        let logger = SpyLogger()
        let link = try makeLink()
        stand.hasFrontWindow = false

        stand.ask(stage, for: link)
        SharePresenter(stage: stage, logger: logger).share(ShareRequest(link: link, subject: "the page of coach coach-1"),
                                                           from: ShareAnchor())

        #expect(stand.answers == [false] && stand.sheets.isEmpty)
        #expect(logger.count(in: .ui, at: .error, mentioning: "could not be presented", "coach coach-1") == 1)
    }
}
