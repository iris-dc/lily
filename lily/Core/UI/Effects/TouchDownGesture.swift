import SwiftUI
import UIKit.UIGestureRecognizerSubclass

/// A finger on a view, heard as it lands and as it leaves. Inside a scroll view a button learns it is pressed about
/// 150 ms after the finger lands, and not at all for a quick tap, since the scroll view first rules out a scroll; a
/// recognizer hears the touch at once. It only listens: it never recognises, so it takes no touch from anything.
struct TouchDownGesture: UIGestureRecognizerRepresentable {
    /// Called with `true` when a finger lands, and `false` when it lifts, is taken away or travels (a scroll).
    let onChange: (Bool) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> TouchDownRecognizer {
        let recognizer = TouchDownRecognizer()
        recognizer.cancelsTouchesInView = false
        recognizer.delegate = context.coordinator
        recognizer.onChange = onChange
        return recognizer
    }

    func updateUIGestureRecognizer(_ recognizer: TouchDownRecognizer, context: Context) {
        recognizer.onChange = onChange
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ recognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }
    }
}

final class TouchDownRecognizer: UIGestureRecognizer {
    var onChange: ((Bool) -> Void)?
    private var start: CGPoint?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard start == nil, let touch = touches.first else { return }
        start = touch.location(in: nil)
        onChange?(true)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let start, let touch = touches.first else { return }
        let place = touch.location(in: nil)
        if hypot(place.x - start.x, place.y - start.y) > DesignTokens.Layout.tapSlop {
            end()
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        end()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        end()
    }

    /// The session's end, for a touch the system took away without saying so.
    override func reset() {
        lift()
    }

    private func end() {
        lift()
        state = .failed
    }

    private func lift() {
        guard start != nil else { return }
        start = nil
        onChange?(false)
    }
}
