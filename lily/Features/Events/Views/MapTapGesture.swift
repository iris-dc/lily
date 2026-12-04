import MapKit
import SwiftUI
import UIKit

/// A tap on a map, heard when the finger lifts. A SwiftUI tap gesture on a `Map` answers, like MapKit's own
/// selection, only once a double-tap zoom is ruled out; a UIKit tap recognizer that recognises beside the map's own
/// has no such wait, and is a tap by UIKit's rules: one finger that neither travelled nor was joined by a second.
/// A touch on one of the map's controls is the control's (`isOnAControl`).
struct MapTapGesture: UIGestureRecognizerRepresentable {
    /// Called with the tap's place in the space of the view the gesture is on.
    let onTap: (CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UITapGestureRecognizer {
        let recognizer = UITapGestureRecognizer()
        recognizer.cancelsTouchesInView = false
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UITapGestureRecognizer, context: Context) {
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
