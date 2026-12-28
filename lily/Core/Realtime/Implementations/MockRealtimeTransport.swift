import Foundation

#if DEBUG
/// An in-memory bus standing in for the realtime API: the mock repositories `post` what the backend would publish,
/// and every live subscription to that channel receives it. Connects anywhere, refuses nothing, and confirms every
/// subscription as it is made.
final class MockRealtimeTransport: RealtimeTransport {
    private struct Subscription {
        let channel: RealtimeChannel
        let continuation: AsyncThrowingStream<RealtimeDelivery, any Error>.Continuation
    }

    private var subscriptions: [UUID: Subscription] = [:]
    private let logger: any Logging

    init(logger: any Logging) {
        self.logger = logger
    }

    func connect(endpoint: URL) async throws {
        logger.debug(.chat, "Mock realtime connected")
    }

    func subscribe(to channel: RealtimeChannel) -> AsyncThrowingStream<RealtimeDelivery, any Error> {
        let id = UUID()
        let (stream, continuation) = AsyncThrowingStream<RealtimeDelivery, any Error>.makeStream()
        subscriptions[id] = Subscription(channel: channel, continuation: continuation)
        continuation.yield(.subscribed)
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor [weak self] in self?.subscriptions[id] = nil }
        }
        return stream
    }

    func disconnect() async {
        let open = subscriptions.values
        subscriptions.removeAll()
        open.forEach { $0.continuation.finish() }
        logger.debug(.chat, "Mock realtime disconnected")
    }

    /// Delivers to every subscriber of `channel`; nobody listening is fine.
    func post(_ envelope: RealtimeEnvelope, to channel: RealtimeChannel) {
        subscriptions.values.filter { $0.channel == channel }.forEach { $0.continuation.yield(.envelope(envelope)) }
    }
}
#endif
