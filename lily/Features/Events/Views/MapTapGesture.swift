import MapKit
import SwiftUI
import UIKit.UIGestureRecognizerSubclass

/// A tap on a map, heard when the finger lifts. A SwiftUI tap gesture on a `Map` answers, like MapKit's own
/// selection, only once a double-tap zoom is ruled out; a UIKit recognizer that recognises beside the map's own has
/// no such wait. The recognizer is the app's (`MapTapRecognizer`), because UIKit's tap forgives a finger some
/// tens of points of travel, and a short drag of the map is not a tap. A tap it recognises is its alone: MapKit's
/// own selecting tap must wait for it to fail (`isMapSelectionTap`), so the map never answers one tap twice. A
/// touch on one of the map's controls is the control's (`isOnAControl`), and one on what MapKit lays over the map
/// and answers for itself is MapKit's (`isOnMapFurniture`).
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

        /// The map's own selecting tap stands down for this one: MapKit would answer the same tap half a second
        /// later with a pick of its own, which for crowded pins is the neighbour of the pin already selected.
        func gestureRecognizer(_ recognizer: UIGestureRecognizer,
                               shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            MapTapGesture.isMapSelectionTap(other)
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard !MapTapGesture.isOnAControl(touch.view) else { return false }
            guard let map = MapTapGesture.enclosingMap(of: touch.view) else { return true }
            return !MapTapGesture.isOnMapFurniture(at: touch.location(in: map), in: map)
        }
    }

    /// Whether a recognizer is one of MapKit's single taps that select and deselect. The tap that arms the
    /// one-handed zoom (a tap, then a drag) is the same kind on the same view, but answers to that zoom's
    /// recognizer as its delegate, and has to go on being recognised.
    static func isMapSelectionTap(_ recognizer: UIGestureRecognizer) -> Bool {
        guard let tap = recognizer as? UITapGestureRecognizer,
              tap.numberOfTapsRequired == 1, tap.numberOfTouchesRequired == 1,
              enclosingMap(of: tap.view) != nil else { return false }
        return !(tap.delegate is UIGestureRecognizer)
    }

    /// Whether a point of a map lies on the "Legal" link or the logo: the views MapKit lays over the map that
    /// take no touches of their own. MapKit's selecting tap answers for them by where it fell, so that tap must
    /// be left to it.
    static func isOnMapFurniture(at point: CGPoint, in map: MKMapView) -> Bool {
        let margin = DesignTokens.Layout.mapFurnitureMargin
        return map.subviews.contains { view in
            !view.isUserInteractionEnabled && !view.isHidden && view.alpha > 0 && !view.frame.isEmpty
                && view.frame.insetBy(dx: -margin, dy: -margin).contains(point)
        }
    }

    static func enclosingMap(of view: UIView?) -> MKMapView? {
        var current = view
        while let candidate = current {
            if let map = candidate as? MKMapView { return map }
            current = candidate.superview
        }
        return nil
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

/// One finger down and up again without travelling further than `DesignTokens.Layout.tapSlop` at any moment,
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
        if hypot(place.x - start.x, place.y - start.y) > DesignTokens.Layout.tapSlop {
            state = .failed
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        state = start == nil ? .failed : .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .failed
    }

    override func reset() {
        start = nil
    }
}
