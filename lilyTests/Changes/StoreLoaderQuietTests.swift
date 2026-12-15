import Foundation
import Testing
@testable import lily

/// A load nobody is looking at: its failure is logged and kept, told once by the next call that is not quiet, and
/// forgotten by an answer or a reset, or once the screen that asked took it to tell it itself.
@MainActor
struct StoreLoaderQuietTests {
    @MainActor
    private final class Script {
        var clock = Date(timeIntervalSince1970: 1_800_000_000)
        var version = 0
        var answer: Result<Int, any Error> = .failure(AppError.bookingsUnavailable)
        var fetches = 0
        let hold = RequestHold()
    }

    private let script = Script()
    private let identity = FakeIdentityProvider(currentUserID: "u")
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let loader: StoreLoader
    private let fetch: () async throws -> Int

    init() {
        errorCenter = ErrorCenter(logger: logger)
        let script = script
        loader = StoreLoader(noun: "things",
                             category: .coaches,
                             identity: identity,
                             errorCenter: errorCenter,
                             logger: logger,
                             now: { script.clock },
                             version: { script.version })
        fetch = {
            await script.hold.wait()
            script.fetches += 1
            return try script.answer.get()
        }
    }

    /// How often the popup was raised: every report leaves one line.
    private var reports: Int { logger.count(in: .ui, at: .info, mentioning: "Presenting error") }

    private func loadIfStale(quietly: Bool) async {
        await loader.loadIfStale(quietly: quietly, fetch: fetch, apply: { _ in })
    }

    private func reload(quietly: Bool) async {
        await loader.reload(quietly: quietly, fetch: fetch, apply: { _ in })
    }

    @Test func aQuietFailureIsLoggedAndReportsNothing() async {
        await loadIfStale(quietly: true)

        #expect(loader.loadFailed && errorCenter.current == nil && reports == 0)
        #expect(logger.count(in: .coaches, at: .error, mentioning: "things", "failed") == 1)

        await loadIfStale(quietly: true)
        #expect(script.fetches == 1 && reports == 0, "the cooldown holds for a quiet call too, and it stays quiet")
    }

    /// The call that is not quiet tells what the quiet one kept, also while the cooldown keeps it from asking,
    /// and tells it once.
    @Test func theNextCallThatIsNotQuietTellsTheFailureOnce() async {
        await loadIfStale(quietly: true)

        await loadIfStale(quietly: false)
        #expect(script.fetches == 1 && errorCenter.current?.error == .bookingsUnavailable && reports == 1)

        await loadIfStale(quietly: false)
        #expect(script.fetches == 1 && reports == 1, "told once")
    }

    /// A failure of a call that is not quiet is reported at once and leaves nothing to tell later.
    @Test func aFailureThatWasReportedIsNotToldAgain() async {
        await reload(quietly: false)
        #expect(reports == 1)

        await loadIfStale(quietly: false)
        await loadIfStale(quietly: true)
        #expect(script.fetches == 1 && reports == 1)
    }

    @Test func anAnswerLeavesNothingToTell() async {
        await loadIfStale(quietly: true)
        script.version += 1
        script.answer = .success(1)

        await loadIfStale(quietly: true)
        await loadIfStale(quietly: false)
        await reload(quietly: false)

        #expect(script.fetches == 3 && !loader.loadFailed && errorCenter.current == nil && reports == 0)
    }

    /// A pull-to-refresh after a quiet failure asks again: what it meets is what is told, once.
    @Test func aReloadThatFailsAgainTellsItsOwnFailureOnce() async {
        await loadIfStale(quietly: true)
        script.answer = .failure(AppError.network)

        await reload(quietly: false)

        #expect(script.fetches == 2 && errorCenter.current?.error == .network && reports == 1)
    }

    /// A call that is not quiet and joins a quiet load in flight is looking: it tells what that load met.
    @Test func aCallThatJoinsAQuietLoadTellsItsFailure() async {
        script.hold.isEnabled = true
        let (loader, fetch) = (loader, fetch)
        let quiet = Task { await loader.reload(quietly: true, fetch: fetch, apply: { _ in }) }
        await settle(until: { script.hold.isHolding })
        let looking = Task { await loader.reload(quietly: false, fetch: fetch, apply: { _ in }) }
        await drain()

        script.hold.release()
        await quiet.value
        await looking.value

        #expect(script.fetches == 1 && errorCenter.current?.error == .bookingsUnavailable && reports == 1)
    }

    /// A screen that read quietly and tells the failure itself takes it: handed over once, and told by no
    /// later call, also while the cooldown keeps that call from asking.
    @Test func aFailureTheAskingScreenTookIsToldByNoLaterCall() async {
        await loadIfStale(quietly: true)

        #expect(loader.takeUntoldFailure() as? AppError == .bookingsUnavailable)
        #expect(loader.takeUntoldFailure() == nil, "handed over once")
        #expect(logger.count(in: .coaches, at: .debug, mentioning: "things", "taken by the screen") == 1)

        await loadIfStale(quietly: false)
        #expect(script.fetches == 1 && errorCenter.current == nil && reports == 0, "nothing is left to tell")
        #expect(loader.loadFailed, "the list still says its last read failed")
    }

    /// Nothing is handed over that was reported, that an answer cleared, or that was kept for another caller.
    @Test func nothingIsTakenThatIsNotKeptForTheCaller() async {
        await reload(quietly: false)
        #expect(loader.takeUntoldFailure() == nil && reports == 1, "a failure told aloud is spent")

        await reload(quietly: true)
        identity.currentUserID = "someone-else"
        #expect(loader.takeUntoldFailure() == nil, "kept for the caller it was made for")
        identity.currentUserID = "u"
        #expect(loader.takeUntoldFailure() != nil)
    }

    @Test func aResetForgetsTheFailureNobodyWasToldOf() async {
        await loadIfStale(quietly: true)
        loader.reset()
        script.answer = .success(1)

        await loadIfStale(quietly: false)

        #expect(script.fetches == 2 && errorCenter.current == nil && reports == 0)
    }

    /// A failure kept for one caller is not told to the next, whose own load left nothing to say.
    @Test func anotherCallerIsNotToldTheFirstOnesFailure() async {
        await loadIfStale(quietly: true)
        identity.currentUserID = "someone-else"
        script.answer = .failure(CancellationError())

        await loadIfStale(quietly: false)

        #expect(script.fetches == 2 && errorCenter.current == nil && reports == 0)
    }
}
