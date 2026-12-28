import Foundation

/// Where the realtime API lives. `nil` means no realtime for now: chat catches up over REST, and the question is asked
/// again on the next foreground, or sooner, a bounded number of times, while `mayLearnEndpoint` says the answer is
/// only not known yet.
protocol RealtimeEndpointProvider {
    func endpoint() async -> URL?
    /// Whether a `nil` just answered may turn into an endpoint by itself: what names it has not been read yet.
    var mayLearnEndpoint: Bool { get }
}

extension RealtimeEndpointProvider {
    var mayLearnEndpoint: Bool { false }
}
