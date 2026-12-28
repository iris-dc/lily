import Foundation

/// What a subscription's stream carries: the API's confirmation, once, and then the channel's events. Until the
/// confirmation nothing published on the channel is delivered, so whoever recovers over REST what a room missed
/// reads it after this, or reads it again.
nonisolated enum RealtimeDelivery: Hashable, Sendable {
    case subscribed
    case envelope(RealtimeEnvelope)
}
