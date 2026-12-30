import Foundation
import Testing
@testable import lily

/// The loader and the disk cache shut for a session's end and are open again for the session that follows it,
/// over a real `SessionController`: each is shut by its last word and opened by the end, so the end has to be
/// told whatever happens during the last word. Folders of the test's own, never the process-wide ones.
@MainActor
struct AttachmentHandOverTests {
    private let chat = FakeChatRepository()
    private let logger = SpyLogger()
    private let clock = DateClock()
    private let message = ChatMessage.fixture(id: "m1", groupID: "g1")
    private let directory = FileManager.default.temporaryDirectory.appending(path: "hand-over-cache-\(UUID().uuidString)")
    private let previewDirectory = FileManager.default.temporaryDirectory
        .appending(path: "hand-over-previews-\(UUID().uuidString)")
    /// A URL cache of the test's own, never the process-wide one the app's sweep empties.
    private let responses = URLCache(memoryCapacity: 1 << 20,
                                     diskCapacity: 1 << 22,
                                     directory: FileManager.default.temporaryDirectory
                                         .appending(path: "hand-over-responses-\(UUID().uuidString)"))

    private func makeCache() -> DiskAttachmentCache {
        DiskAttachmentCache(directory: directory,
                            previewDirectory: previewDirectory,
                            responseCache: responses,
                            logger: logger) { [clock] in clock.now }
    }

    private func makeLoader(_ backend: StubBackend, cache: DiskAttachmentCache) -> AttachmentLoader {
        AttachmentLoader(repository: chat,
                         cache: cache,
                         session: backend.makeSession(),
                         logger: logger,
                         previewDirectory: previewDirectory) { [clock] in clock.now }
    }

    private func attachment(on backend: StubBackend) -> lily.Attachment {
        .fixture(id: "a1",
                 url: backend.baseURL.appending(path: "/chat/g1/a1"),
                 thumbnailUrl: backend.baseURL.appending(path: "/chat/g1/a1/thumb"),
                 expiresAt: clock.now.addingTimeInterval(3600))
    }

    private func removeFolders() {
        for folder in [directory, previewDirectory] { try? FileManager.default.removeItem(at: folder) }
    }

    /// The observers ahead of `slow` have had their last word, the `count`th `slow` hears. The cache sweeps on
    /// a queue of its own, so this waits on the clock, not on main-actor yields.
    private func lastWordsSaid(before slow: SpySessionObserver, count: Int = 1) async throws {
        let deadline = ContinuousClock.now + .seconds(5)
        while slow.willEndCount < count, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(2)) }
        #expect(slow.willEndCount == count)
    }

    /// A session with the loader, the cache and one more observer that can hold its last word, its user signed
    /// in and their picture downloaded and kept.
    private func signedInWithAPictureKept(on backend: StubBackend,
                                          _ session: SessionHarness,
                                          slow: SpySessionObserver) async throws -> (AttachmentLoader, DiskAttachmentCache) {
        let cache = makeCache()
        let loader = makeLoader(backend, cache: cache)
        for observer in [loader, cache, slow] as [any SessionObserver] { session.controller.addObserver(observer) }
        await session.controller.signIn(with: .apple)
        let kept = try await loader.file(for: attachment(on: backend), variant: .full, in: message)
        #expect(cache.fileURL(for: "a1", variant: .full) == kept && backend.requests.count == 1)
        return (loader, cache)
    }

    /// Somebody else signs in while a sign-out has its last word. The first account's file is swept in that
    /// word; the loader and the cache, shut for the end, hear the end before anyone is signed in again and
    /// serve the second account: its file is fetched and kept.
    @Test func theLoaderAndTheCacheServeTheAccountThatSignsInInsideALastWord() async throws {
        let backend = StubBackend(json: "full-bytes")
        let session = SessionHarness()
        let slow = SpySessionObserver()
        defer { removeFolders() }
        let (loader, cache) = try await signedInWithAPictureKept(on: backend, session, slow: slow)
        session.auth.signInResult = .success(AuthSession(user: AuthUser(id: "u-2", email: "other@example.com")))
        slow.holdsWillEnd = true

        let signingOut = Task { await session.controller.signOut() }
        try await lastWordsSaid(before: slow)
        #expect(cache.fileURL(for: "a1", variant: .full) == nil, "the first account's file went with its last word")
        let signingIn = Task { await session.controller.signIn(with: .google) }
        await drain()
        slow.releaseWillEnd()
        await signingOut.value
        let signedIn = await signingIn.value
        #expect(signedIn && session.controller.state.user?.id == "u-2")

        let url = try await loader.file(for: attachment(on: backend), variant: .full, in: message)

        #expect(try Data(contentsOf: url) == Data("full-bytes".utf8) && cache.fileURL(for: "a1", variant: .full) == url)
        #expect(backend.requests.count == 2, "fetched for the second account, not served from the first's")
    }

    /// The one change of state a last word can still meet is a choice to browse. It stands, and the end is told
    /// all the same: the loader and the cache are open for whoever signs in next, with no relaunch between.
    @Test func aChoiceToBrowseInsideALastWordLeavesTheLoaderAndTheCacheOpen() async throws {
        let backend = StubBackend(json: "full-bytes")
        let session = SessionHarness()
        let slow = SpySessionObserver()
        defer { removeFolders() }
        let (loader, cache) = try await signedInWithAPictureKept(on: backend, session, slow: slow)
        await session.controller.signOut()
        slow.holdsWillEnd = true

        let signingOut = Task { await session.controller.signOut() }
        try await lastWordsSaid(before: slow, count: 2)
        session.controller.continueAsGuest()
        slow.releaseWillEnd()
        await signingOut.value
        #expect(session.controller.state == .guest && slow.endCount == 2)
        await session.controller.signIn(with: .google)

        let url = try await loader.file(for: attachment(on: backend), variant: .full, in: message)

        #expect(cache.fileURL(for: "a1", variant: .full) == url && backend.requests.count == 2)
    }
}
