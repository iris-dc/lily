import MapKit
import SwiftUI
import UIKit.UIGestureRecognizerSubclass

/// A tap on a map, heard when the finger lifts. A SwiftUI tap gesture on a `Map` answers, like MapKit's own
/// selection, only once a double-tap zoom is ruled out; a UIKit recognizer that recognises beside the map's own has
/// no such wait. The recognizer is the app's (`MapTapRecognizer`), because UIKit's tap forgives a finger some
/// tens of points of travel, and a short drag of the map is not a tap. A touch on one of the map's controls is the
/// control's (`isOnAControl`).
struct MapTapGesture: UIGestureRecognizerRepresentable {
    /// Called with the tap's place in the space of the view the gesture is on.
    let onTap: (CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> MapTapRecognizer {
        let recognizer = MapTapRecognizer()
        recognizer.cancelsTouchesInView = false
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: MapTapRecognizer, context: Context) {
        guard recognizer.state == .ended else { return }
        onTap(context.converter.localLocation)
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ recognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            !MapTapGesture.isOnAControl(touch.view)
        }
    }

    /// Whether the view a touch landed on is a control or sits inside one. MapKit's own controls are plain views
    /// by their declarations, whatever they are built from, so they are named.
    static func isOnAControl(_ view: UIView?) -> Bool {
        var current = view
        while let candidate = current {
            if candidate is UIControl || candidate is MKUserTrackingButton || candidate is MKCompassButton
                || candidate is MKScaleView {
                return true
            }
            current = candidate.superview
        }
        return false
    }
}

/// One finger down and up again without travelling further than `DesignTokens.Layout.mapTapSlop` at any moment,
/// and with no second finger joining it: recognised as the finger lifts.
final class MapTapRecognizer: UIGestureRecognizer {
    private var start: CGPoint?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard start == nil, event.allTouches?.count == 1, let touch = touches.first else {
            state = .failed
            return
        }
        start = touch.location(in: nil)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let start, let touch = touches.first else { return }
        let place = touch.location(in: nil)
        if hypot(place.x - start.x, place.y - start.y) > DesignTokens.Layout.mapTapSlop {
            state = .failed
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        state = start == nil ? .failed : .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .cancelled
    }

    override func reset() {
        start = nil
    }
}
