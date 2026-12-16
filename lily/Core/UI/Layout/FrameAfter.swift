import QuartzCore

/// Runs a piece of work in the next frame the screen draws. A view that changes on an animation starts moving
/// from the frame after the change, and where the change builds cards that frame comes several late; a page
/// asked to scroll in the update that makes the change counts its time from the asking, and has run that far
/// ahead before the cards' first step. Asked from here, the page starts in the frame the cards do.
@MainActor
final class FrameAfter: NSObject {
    private var link: CADisplayLink?
    private var work: (() -> Void)?

    /// `work` runs once, in the next frame; work an earlier call left waiting is dropped for it.
    func run(_ work: @escaping () -> Void) {
        cancel()
        self.work = work
        let link = CADisplayLink(target: self, selector: #selector(frame))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    /// Drops the work that waits, if any.
    func cancel() {
        link?.invalidate()
        link = nil
        work = nil
    }

    @objc private func frame() {
        let work = work
        cancel()
        work?()
    }
}

/// The next frame the screen draws, awaited: what was changed before it has been drawn when this returns.
@MainActor
func nextFrame() async {
    let frame = FrameAfter()
    await withCheckedContinuation { continuation in
        frame.run { continuation.resume() }
    }
}
