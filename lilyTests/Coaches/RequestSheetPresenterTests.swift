import SwiftUI
import Testing
import UIKit
@testable import lily

/// Where a host's sheet hangs from: raising it and taking it down present and dismiss the sheet without
/// running the body of the view it hangs from, and a sheet the system takes down is told to its host, which
/// is then told that it has gone.
@MainActor
struct RequestSheetPresenterTests {
    /// A view that hangs a host's sheet from what it draws and says each time its body ran.
    private struct Hanger: View {
        let host: PackRequestSheetHost
        let bodies: Recorded<Void>

        var body: some View {
            bodies.record()
            return Color.clear.requestSheet(of: host) { _ in Color.clear }
        }
    }

    /// Puts a view that hangs the sheet of `host` on a phone's screen.
    private func show(_ host: PackRequestSheetHost, _ bodies: Recorded<Void>) throws -> UIWindow {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Hanger(host: host, bodies: bodies))
        window.isHidden = false
        window.layoutIfNeeded()
        return window
    }

    @Test func aSheetRaisedAndTakenDownRunsNoBodyOfTheViewItHangsFrom() async throws {
        let harness = PlayerPackHarness()
        let bodies = Recorded<Void>()
        let window = try show(harness.sheet, bodies)
        let controller = try #require(window.rootViewController)
        let drawn = bodies.values.count
        #expect(drawn > 0, "the view is on screen")

        _ = harness.makeRaisedRequest()
        await settleOnScreen { controller.presentedViewController != nil }
        #expect(bodies.values.count == drawn, "the sheet rises from the presenter's own body")

        harness.sheet.yield()
        await settleOnScreen { controller.presentedViewController == nil }
        #expect(bodies.values.count == drawn, "and goes down the same way")
        window.isHidden = true
    }

    /// The system takes down the sheet of a request that went through before the caller was led on, as a
    /// swipe does: the host hears that its sheet was dismissed, and then that it has gone, which is when it
    /// leads on.
    @Test func aSheetTheSystemTakesDownIsToldToItsHost() async throws {
        let harness = PlayerPackHarness()
        let window = try show(harness.sheet, Recorded<Void>())
        let controller = try #require(window.rootViewController)
        let request = harness.makeRaisedRequest()
        await request.submit()
        let asked = try #require(request.sent?.id)
        await settleOnScreen { controller.presentedViewController?.isBeingPresented == false }

        let sheet = try #require(controller.presentedViewController)
        let presentation = try #require(sheet.presentationController)
        sheet.dismiss(animated: false)
        presentation.delegate?.presentationControllerDidDismiss?(presentation)

        await settleOnScreen { harness.ledOn.values.count == 1 }
        #expect(harness.sheet.presented == nil, "the binding's word reaches the host")
        #expect(harness.ledOn.values == [.pack(id: asked)], "and so does the word that the sheet has gone")
        window.isHidden = true
    }
}
