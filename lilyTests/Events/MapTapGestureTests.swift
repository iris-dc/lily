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
}
