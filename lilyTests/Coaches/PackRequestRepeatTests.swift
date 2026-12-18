import Foundation
import Testing
@testable import lily

/// A pack asked for again after nobody learnt what became of the first request: the id the device kept for it,
/// what it is kept for and for how long, and whose it is.
@MainActor
struct PackRequestRepeatTests {
    private let harness = PlayerPackHarness()
    private var packs: FakePackRepository { harness.packs }

    /// A request the backend stores while its answer and the look-up under its id are both lost; its sheet says
    /// why and is then closed. Answers the id the request went out under.
    private func askAndLearnNothing() async -> String {
        let sheet = harness.makeRaisedRequest()
        packs.lostAnswerError = AppError.network
        packs.lookupError = AppError.network
        await sheet.submit()
        packs.lookupError = nil
        #expect(sheet.sent == nil && harness.presentedError == .network && packs.stored.count == 1)
        harness.sheet.dismissed()
        harness.sheet.sheetGone()
        return sheet.request.clientPackId
    }

    /// The next sheet for the same pack goes out under the same id: the backend answers the pack it stored, the
    /// sheet says the request was sent, and no second request waits beside the first. A request seen to land is
    /// settled, so the sheet after that asks under an id of its own.
    @Test func aRepeatOnANewSheetFindsTheStoredPackUnderTheIdTheDeviceKept() async {
        let id = await askAndLearnNothing()
        #expect(harness.ledOn.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty,
                "a sheet closed on a request nobody saw land leads nowhere")

        let again = harness.makeRaisedRequest()
        #expect(again.request.clientPackId == id, "the same coach, offer and pack: the same id")
        await again.submit()

        #expect(again.sent?.id == id && again.sent?.status == .pending && harness.store.pack(id: id) != nil)
        #expect(harness.held.replays == [id] && packs.requests.count == 1, "the repeat is answered as one")
        #expect(packs.stored.count == 1, "never a second waiting request")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack request \(id)", "taken up again") == 1)

        #expect(harness.makeRequestViewModel().request.clientPackId != id, "seen to land, the id is spent")
    }

    /// The id is for what was asked: another pack of the offer, the same pack at another price, sessions of
    /// another length and another caller each get an id of their own, and none of them costs this one its id.
    @Test func anotherPackAnotherPriceAnotherLengthAndAnotherCallerGetIdsOfTheirOwn() async {
        let id = await askAndLearnNothing()

        #expect(harness.makeRequestViewModel(pack: .fixture(sessions: 10, euros: 400)).request.clientPackId != id)
        #expect(harness.makeRequestViewModel(pack: .fixture(euros: 200)).request.clientPackId != id)
        let longer = CoachOffer.fixture(minutes: 90, packs: PlayerPackHarness.lesson.packs)
        #expect(harness.makeRequestViewModel(offer: longer).request.clientPackId != id)
        #expect(harness.makeRequestViewModel().request.clientPackId == id)

        harness.identity.currentUserID = "u-other"
        #expect(harness.makeRequestViewModel().request.clientPackId != id, "an id is its caller's alone")
        harness.identity.currentUserID = TestFixtures.user.id
        #expect(harness.makeRequestViewModel().request.clientPackId == id)
    }

    /// The ids are kept with the session's snapshots, one small file per caller: they outlive the sheet and the
    /// object that kept them, and go when the session ends. A sheet that sent nothing keeps nothing.
    @Test func theIdOutlivesItsSheetAndGoesWithTheSession() async {
        let unsent = harness.makeRaisedRequest()
        harness.sheet.dismissed()
        #expect(harness.snapshots.saveCount == 0, "an id matters once it went out")
        #expect(harness.makeRequestViewModel().request.clientPackId != unsent.request.clientPackId)

        let id = await askAndLearnNothing()
        #expect(harness.snapshots.storedFiles == ["pack-requests.u-1.json"] && harness.snapshots.saveCount == 1)
        #expect(!harness.logger.messages(in: .cache).contains { $0.contains("u-1") }, "whose request it is stays out of the log")

        harness.snapshots.sessionDidEnd()

        #expect(harness.makeRequestViewModel().request.clientPackId != id)
    }

    /// What the caller's packs hold under the kept id decides. A request that still waits keeps its id, so the
    /// repeat finds it; one the coach approved since is no request to repeat, and the next one is new.
    @Test func theIdIsKeptOnlyWhileItsRequestMayStillWait() async throws {
        let id = await askAndLearnNothing()
        await harness.store.reload(as: .booker)
        #expect(harness.store.pack(id: id)?.status == .pending && harness.makeRequestViewModel().request.clientPackId == id)

        let stored = try #require(packs.stored[id])
        packs.stored[id] = stored.approving(at: .now)
        await harness.store.reload(as: .booker)

        #expect(harness.makeRequestViewModel().request.clientPackId != id, "an approved pack is not asked for again by its id")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack \(id) no longer waits") == 1)
    }

    /// The request landed unseen and was turned down since, and the caller's packs were not read again: the
    /// repeat finds it ended. That is no request sent: the pack is asked for anew, under an id of its own, and
    /// that request is the one that waits and that the sheet shows.
    @Test func aRepeatThatFindsTheEarlierRequestEndedAsksAnew() async throws {
        let id = await askAndLearnNothing()
        let stored = try #require(packs.stored[id])
        packs.stored[id] = stored.declining(at: .now)

        let again = harness.makeRequestViewModel()
        #expect(again.request.clientPackId == id)
        await again.submit()

        let sent = try #require(again.sent)
        #expect(sent.id != id && sent.status == .pending && again.request.clientPackId == sent.id && !again.isRequesting)
        #expect(harness.held.replays == [id] && packs.requests.map { $0.clientPackId } == [id, sent.id])
        #expect(packs.stored[id]?.status == .declined && packs.stored.count == 2)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack request \(id) had ended") == 1)
        #expect(harness.logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "nothing is reported for it")
        #expect(harness.makeRequestViewModel().request.clientPackId != sent.id, "the new request was seen to land")
    }

    /// The request landed unseen and the coach approved it since, and the caller's packs were not read in this
    /// launch, so the kept id is taken up: the repeat finds a pack that is theirs already. Nothing is asked on
    /// that tap: the sheet is told the pack, which it shows as theirs, and the id is spent, so a sheet opened
    /// after it asks for another pack under an id of its own.
    @Test func aRepeatThatFindsThePackApprovedAsksForNothingAndSaysItIsTheirs() async throws {
        let id = await askAndLearnNothing()
        let stored = try #require(packs.stored[id])
        packs.stored[id] = stored.approving(at: .now)

        let again = harness.makeRaisedRequest()
        #expect(again.request.clientPackId == id, "unread, the caller's packs say nothing of the kept id")
        await again.submit()

        let held = try #require(again.sent)
        #expect(held.id == id && held.status == .active && harness.sheet.sent == held && !again.isRequesting)
        #expect(harness.held.replays == [id] && packs.requests.count == 1 && packs.stored.count == 1, "no second pack")
        #expect(PackRequestSentPage.Words(for: held).title == AppBranding.Coaches.PlayerPacks.alreadyYours)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack \(id) is the caller's already") == 1)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "went through") == 0)
        await harness.letTheSheetStandWhole()
        #expect(harness.ledOnUnderSheet.values == [.pack(id: id)], "the way to it: My sessions, with the pack in view")

        let next = harness.makeRequestViewModel()
        #expect(next.request.clientPackId != id, "another pack of the kind is a new request")
    }

    /// The kept id is taken up without a connection: the first tap never reaches the backend. The next one
    /// finds the pack approved. A tap that failed makes nothing this sheet's own: the pack is the caller's
    /// already, and nothing is asked.
    @Test func aFailedTapMakesNoPackThisSheetsRequest() async throws {
        let id = await askAndLearnNothing()
        let stored = try #require(packs.stored[id])
        packs.stored[id] = stored.approving(at: .now)
        let again = harness.makeRaisedRequest()
        harness.held.unsentErrors = [.network]
        packs.lookupError = AppError.network
        await again.submit()
        #expect(again.sent == nil && again.request.clientPackId == id && harness.held.replays.isEmpty)

        packs.lookupError = nil
        await again.submit()

        #expect(again.sent?.id == id && again.sent?.status == .active && packs.requests.count == 1 && packs.stored.count == 1)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack \(id) is the caller's already") == 1)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "went through") == 0)
    }

    /// The same sheet asks twice: its first request landed unseen and the coach approved it before the second
    /// try. The caller holds that pack: the sheet says so, as for any pack found approved, and asks for no other.
    @Test func aPackThisSheetAskedForAndFindsApprovedIsTheirsToo() async throws {
        let sheet = harness.makeRaisedRequest()
        packs.lostAnswerError = AppError.network
        packs.lookupError = AppError.network
        await sheet.submit()
        packs.lookupError = nil
        let id = sheet.request.clientPackId
        let stored = try #require(packs.stored[id])
        packs.stored[id] = stored.approving(at: .now)

        await sheet.submit()

        #expect(sheet.sent?.id == id && sheet.sent?.status == .active && sheet.request.clientPackId == id)
        #expect(harness.held.replays == [id] && packs.requests.count == 1 && packs.stored.count == 1)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Pack \(id) is the caller's already") == 1)
    }
}
