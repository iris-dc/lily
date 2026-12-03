import Testing
@testable import lily

@MainActor
struct ChatHistoryCacheSessionTests {
    /// The bubbles' linked text is read from the rooms' messages, so it goes when they go.
    @Test func theSessionsEndForgetsTheLinkedTextWithTheRooms() {
        let linkedText = MessageLinks()
        let cache = InMemoryChatHistoryCache(linkedText: linkedText, logger: SpyLogger())
        let text = "pitch https://example.com/pitch"
        _ = linkedText.attributed(text)
        #expect(linkedText.holds(text))

        cache.sessionDidEnd()

        #expect(!linkedText.holds(text))
        #expect(cache.cachedGroupIDs.isEmpty)
    }
}
