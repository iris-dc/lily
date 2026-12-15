import Foundation
import Testing
import UIKit
@testable import lily

/// A stage that puts nothing on screen: it records what it was asked to present and answers as the test says,
/// at once or, like a presentation still on its way, when the test lets it.
@MainActor
final class FakeShareStage: ShareStage {
    /// Whether the system takes the sheet.
    var takesSheet = true
    /// Keeps the answers back until `settle()`.
    var holdsAnswers = false
    private(set) var links: [URL] = []
    private(set) var anchors: [ShareAnchor] = []
    private var held: [(Bool) -> Void] = []

    func present(_ link: URL, from anchor: ShareAnchor, done: @escaping (Bool) -> Void) {
        links.append(link)
        anchors.append(anchor)
        if holdsAnswers {
            held.append(done)
        } else {
            done(takesSheet)
        }
    }

    /// The presentation in flight has ended: every ask kept back is answered.
    func settle() {
        let waiting = held
        held = []
        waiting.forEach { $0(takesSheet) }
    }
}

/// A window of the test's own with a root controller, for the app's `WindowShareStage` to present on: in the
/// host app's scene where it has one, so a presentation runs as it does in the app. The stage it makes presents
/// plain controllers, which the stand keeps with the answers the stage gave.
@MainActor
final class ShareStageStand {
    let window: UIWindow
    let root = UIViewController()
    /// The sheets the stage asked for, in order.
    private(set) var sheets: [UIViewController] = []
    /// What the stage answered, in order.
    private(set) var answers: [Bool] = []
    /// How the sheets present; `.popover` gives them the source a regular width asks for.
    var sheetStyle = UIModalPresentationStyle.automatic
    /// Whether the app has a window in front: this one, when it has.
    var hasFrontWindow = true

    init() {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        window = scene.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = root
        window.isHidden = false
    }

    func makeStage() -> WindowShareStage {
        WindowShareStage(makeSheet: { [self] _ in makeSheet() }, frontWindow: { [self] in hasFrontWindow ? window : nil })
    }

    private func makeSheet() -> UIViewController {
        let sheet = UIViewController()
        sheet.modalPresentationStyle = sheetStyle
        sheets.append(sheet)
        return sheet
    }

    /// Asks `stage` for the sheet from `anchor` (one without a view when none is given); the answer lands in
    /// `answers` when the stage gives it.
    func ask(_ stage: WindowShareStage, for link: URL, from anchor: ShareAnchor? = nil) {
        stage.present(link, from: anchor ?? ShareAnchor()) { [self] in answers.append($0) }
    }

    /// The controller on top of everything the window presents.
    var top: UIViewController {
        var controller: UIViewController = root
        while let presented = controller.presentedViewController { controller = presented }
        return controller
    }

    /// Nothing the window presents is on its way in or out.
    var isStill: Bool {
        var controller: UIViewController? = root
        while let current = controller {
            if current.transitionCoordinator != nil || current.isBeingPresented || current.isBeingDismissed { return false }
            controller = current.presentedViewController
        }
        return true
    }

    /// Takes the window off screen with everything it presents.
    func close() {
        root.dismiss(animated: false)
        window.isHidden = true
    }
}

/// How long `settleOnScreen` gives a presentation before it fails: several times what UIKit's slowest one takes.
private let onScreenLimit = Duration.seconds(10)

/// Waits on the wall clock until `condition` holds: a UIKit transition ends in real time, which no number of
/// yields brings closer. Bounded, so a regression fails at the call site instead of hanging.
@MainActor
func settleOnScreen(until condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async {
    let clock = ContinuousClock()
    let deadline = clock.now + onScreenLimit
    while !condition() && clock.now < deadline {
        try? await Task.sleep(for: .milliseconds(20))
    }
    let held = condition()
    #expect(held, "condition still false after \(onScreenLimit)", sourceLocation: sourceLocation)
}
