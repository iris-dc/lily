import MapKit
import Testing
import UIKit
@testable import lily

@MainActor
@Suite("MapTapGesture")
struct MapTapGestureTests {
    @Test("A touch on a control, or on a view inside one, is the control's")
    func onAControl() {
        let button = UIButton()
        let label = UIView()
        button.addSubview(label)
        #expect(MapTapGesture.isOnAControl(button))
        #expect(MapTapGesture.isOnAControl(label))
    }

    @Test("MapKit's controls count though they are declared as plain views")
    func onAMapControl() {
        let tracking = MKUserTrackingButton(mapView: nil)
        let glass = UIView()
        tracking.addSubview(glass)
        #expect(MapTapGesture.isOnAControl(tracking))
        #expect(MapTapGesture.isOnAControl(glass))
        #expect(MapTapGesture.isOnAControl(MKCompassButton(mapView: nil)))
        #expect(MapTapGesture.isOnAControl(MKScaleView(mapView: nil)))
    }

    @Test("A touch on the map's own views, or on none, is not")
    func onTheMap() {
        let map = UIView()
        let content = UIView()
        map.addSubview(content)
        #expect(!MapTapGesture.isOnAControl(content))
        #expect(!MapTapGesture.isOnAControl(nil))
    }

    /// A map laid out, with its own recognizers and the views it lays over itself.
    private func makeMap() -> MKMapView {
        let map = MKMapView(frame: CGRect(x: 0, y: 0, width: 390, height: 800))
        map.layoutIfNeeded()
        return map
    }

    private func recognizers(under view: UIView) -> [UIGestureRecognizer] {
        (view.gestureRecognizers ?? []) + view.subviews.flatMap(recognizers(under:))
    }

    private func isSingleTap(_ recognizer: UIGestureRecognizer) -> Bool {
        guard let tap = recognizer as? UITapGestureRecognizer else { return false }
        return tap.numberOfTapsRequired == 1 && tap.numberOfTouchesRequired == 1
    }

    @Test("MapKit's selecting taps stand down; the tap that arms the one-handed zoom, and every other gesture, do not")
    func selectionTaps() {
        let map = makeMap()
        let all = recognizers(under: map)
        let standingDown = all.filter(MapTapGesture.isMapSelectionTap)

        #expect(!standingDown.isEmpty, "the map has a selecting tap")
        #expect(standingDown.allSatisfy { isSingleTap($0) && $0.delegate is MKMapView })
        let zoomArming = all.filter { isSingleTap($0) && $0.delegate is UIGestureRecognizer }
        #expect(!zoomArming.isEmpty, "the map has the one-handed zoom's tap")
        #expect(zoomArming.allSatisfy { !MapTapGesture.isMapSelectionTap($0) })
        #expect(all.filter { !isSingleTap($0) }.allSatisfy { !MapTapGesture.isMapSelectionTap($0) })
    }

    @Test("A single tap that is not a map's is nobody to wait for")
    func tapsElsewhere() {
        let view = UIView()
        let tap = UITapGestureRecognizer()
        view.addGestureRecognizer(tap)
        #expect(!MapTapGesture.isMapSelectionTap(tap))
    }

    @Test("A touch on the map's Legal link or logo is left to MapKit, one on the map beside them is not")
    func furniture() async throws {
        let map = makeMap()
        // The link and the logo take no touches of their own; the map under them does.
        await settle { map.subviews.contains { !$0.isUserInteractionEnabled && !$0.frame.isEmpty } }
        let content = try #require(map.subviews.first { !($0.gestureRecognizers ?? []).isEmpty })
        let laidOver = map.subviews.filter { !$0.isUserInteractionEnabled && !$0.frame.isEmpty }
        try #require(!laidOver.isEmpty)

        for view in laidOver {
            #expect(MapTapGesture.isOnMapFurniture(at: CGPoint(x: view.frame.midX, y: view.frame.midY), in: map))
        }
        #expect(!MapTapGesture.isOnMapFurniture(at: CGPoint(x: map.bounds.midX, y: map.bounds.midY), in: map))
        // The corner the controls stand in is the controls' own (`isOnAControl`), not furniture.
        #expect(!MapTapGesture.isOnMapFurniture(at: CGPoint(x: map.bounds.maxX - 30, y: 20), in: map))
        #expect(MapTapGesture.enclosingMap(of: content) === map && MapTapGesture.enclosingMap(of: UIView()) == nil)
    }
}
