import Foundation

/// Tells MapKit's late answer to a tap from a selection of its own. The map answers every tap as the finger lifts;
/// MapKit reports its pick for the same tap about half a second later (a deselection, then a selection), and where
/// pins crowd it is not always the pin the tap was nearest to, so what it reports in that time is dropped. A
/// selection MapKit reports with no tap before it (an annotation activated through VoiceOver) is its own and stands.
final class MapSelectionEcho {
    private var answeredAt: Date?

    /// The map has answered a tap.
    func tapAnswered(at now: Date) {
        answeredAt = now
    }

    /// Whether a selection MapKit reports at `now` is its answer to the tap the map last answered.
    func isEcho(at now: Date) -> Bool {
        guard let answeredAt else { return false }
        return now.timeIntervalSince(answeredAt) <= AppConfig.Events.mapSelectionEchoSeconds
    }
}
