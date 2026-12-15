import CoreGraphics
import UIKit

/// `ShareStage` on the app's windows: the system's share sheet presented from the controller on top of what the
/// window presents, so it goes up over a sheet as it does over a tab's page. Nothing is kept between two asks but
/// the sheet last put up, and whether that one is still up is UIKit's answer each time, so a share control is
/// never left behind a state that went stale. What is presented comes from `makeSheet`, and the window in front
/// from `frontWindow`, so a test stands it on a window of its own with a plain controller for a sheet.
final class WindowShareStage: ShareStage {
    /// The sheet put up last, for as long as the system holds it.
    private weak var sheet: UIViewController?
    private let makeSheet: @MainActor (URL) -> UIViewController
    private let frontWindow: @MainActor () -> UIWindow?

    init(makeSheet: @escaping @MainActor (URL) -> UIViewController = { WindowShareStage.activitySheet(for: $0) },
         frontWindow: @escaping @MainActor () -> UIWindow? = { WindowShareStage.keyWindow() }) {
        self.makeSheet = makeSheet
        self.frontWindow = frontWindow
    }

    func present(_ link: URL, from anchor: ShareAnchor, done: @escaping (Bool) -> Void) {
        let window = self.window(of: anchor)
        guard let transition = Self.transition(in: window) else {
            done(show(link, from: anchor, in: window))
            return
        }
        // UIKit drops a sheet asked for while another is on its way in or out, without a word: the ask goes
        // behind that transition. The coordinator's answer says only whether an animation was queued, and none
        // is; its completion is the one word on when the transition ended. A turn of the main queue later the
        // controller that left is no longer presented, and the ask starts over, so a transition that followed
        // this one is waited for in its turn. `done` is told at the end of that chain alone.
        _ = transition.animate(alongsideTransition: nil) { _ in
            DispatchQueue.main.async {
                self.present(link, from: anchor, done: done)
            }
        }
    }

    /// Whether the sheet is up when this returns. One at a time: an ask that finds the last sheet up (a second
    /// tap before it covered the control) is answered by that one.
    private func show(_ link: URL, from anchor: ShareAnchor, in window: UIWindow?) -> Bool {
        if let sheet, sheet.presentingViewController != nil, !sheet.isBeingDismissed { return true }
        guard let top = Self.topPresenter(in: window) else { return false }
        let sheet = makeSheet(link)
        Self.aim(sheet.popoverPresentationController, at: anchor, over: top)
        top.present(sheet, animated: true)
        // A presentation UIKit refused leaves the presenter as it was.
        guard top.presentedViewController === sheet else { return false }
        self.sheet = sheet
        return true
    }

    /// The window a share was asked in: the anchor's while its view stands in one, else the one in front.
    private func window(of anchor: ShareAnchor) -> UIWindow? {
        if let window = anchor.view?.window, window.rootViewController != nil { return window }
        return frontWindow()
    }

    /// The system's share sheet for a link.
    static func activitySheet(for link: URL) -> UIViewController {
        UIActivityViewController(activityItems: [link], applicationActivities: nil)
    }

    /// The window the person is in, among the scenes the app has on screen.
    static func keyWindow() -> UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
    }

    /// The controller on top of what `window` presents, leaving out one on its way out: that one presents
    /// nothing any more, and the one under it does once it has gone.
    private static func topPresenter(in window: UIWindow?) -> UIViewController? {
        var top = window?.rootViewController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }

    /// A presentation on its way in or out anywhere in what `window` presents, the lowest first: one that leaves
    /// takes everything over it along. `nil` while all stands still.
    private static func transition(in window: UIWindow?) -> (any UIViewControllerTransitionCoordinator)? {
        var controller = window?.rootViewController
        while let current = controller {
            if let coordinator = current.transitionCoordinator { return coordinator }
            controller = current.presentedViewController
        }
        return nil
    }

    /// Where the sheet points on a regular width, where it is a popover and UIKit refuses one without a source:
    /// at the anchor's view, or with no arrow in the middle of the presenter's view.
    private static func aim(_ popover: UIPopoverPresentationController?, at anchor: ShareAnchor, over top: UIViewController) {
        guard let popover else { return }
        if let view = anchor.view, view.window != nil {
            popover.sourceView = view
            popover.sourceRect = view.bounds
        } else {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(origin: CGPoint(x: top.view.bounds.midX, y: top.view.bounds.midY), size: .zero)
            popover.permittedArrowDirections = []
        }
    }
}
