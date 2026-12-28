import XCTest

extension LilyUITestCase {
    /// Waits until `element`'s label carries `place` followed by the caption's dot and a road distance
    /// ("Beach Mitte · 1.8 km"), in whatever unit and decimal mark the simulator's region gives. The unit alone
    /// proves nothing: " m" is in every tile's "12 members".
    @MainActor
    @discardableResult
    func waitForDistance(to place: String, on element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let pattern = "(?s).*" + NSRegularExpression.escapedPattern(for: place)
            + " · \\d+([.,]\\d+)?\\s?(km|m|mi|ft|yd)\\b.*"
        return waitUntil(element, holds: "label MATCHES %@", pattern, timeout: timeout)
    }
}
