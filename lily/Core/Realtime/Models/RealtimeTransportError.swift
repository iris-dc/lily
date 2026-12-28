import Foundation

/// What a transport reports besides a payload; the controller decides what each means for the connection.
nonisolated enum RealtimeTransportError: Error, Hashable, Sendable {
    /// The token was refused at connect: the session is over until the user signs in again.
    case unauthorized
    /// `onSubscribe` refused the channel: a stale epoch, or the caller is no longer a member.
    case subscribeRefused
    /// Nothing can be heard for now: no realtime API is wired in or its endpoint is not usable, no token could be
    /// had for the socket, the API refused the handshake as the client's fault (the backend's switch is off), or
    /// it refused a subscribe for a reason it does not name. The controller stops and chat catches up over REST.
    case unavailable
    /// The connection dropped; a reconnect with backoff follows.
    case connectionLost
}
