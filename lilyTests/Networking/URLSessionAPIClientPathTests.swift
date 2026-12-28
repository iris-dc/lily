import Foundation
import Testing
@testable import lily

/// What the real client puts on the wire for a path that carries a character a URL reads as structure.
@MainActor
struct URLSessionAPIClientPathTests {
    private func makeClient(_ backend: StubBackend) -> URLSessionAPIClient {
        URLSessionAPIClient(session: backend.makeSession(),
                            baseURL: backend.baseURL,
                            identity: FakeIdentityProvider(),
                            logger: SpyLogger())
    }

    /// A hand-added player's id is `manual#<id>`. Unencoded, the `#` would start a fragment and the removal would
    /// be sent to `.../members/manual`; the client sends it as `%23`, one path segment.
    @Test func aHashInAPathSegmentIsSentEncoded() async throws {
        let backend = StubBackend(status: 204)
        let memberID = EntryMember.manualID(forClientMemberID: "01KD3XAMPLE0000000000000AB")
        let repository = RemoteTournamentRepository(client: makeClient(backend))

        #expect(try await repository.leave(id: "t", entryID: "e1", userID: memberID) == nil)

        let request = try #require(backend.requests.first)
        let url = try #require(request.url)
        #expect(request.httpMethod == "DELETE" && url.fragment == nil)
        #expect(url.absoluteString.hasSuffix("/entries/e1/members/manual%2301kd3xample0000000000000ab"),
                "the request went to \(url.absoluteString)")
        #expect(url.pathComponents.last == memberID, "one segment, read back as the id")
    }
}
