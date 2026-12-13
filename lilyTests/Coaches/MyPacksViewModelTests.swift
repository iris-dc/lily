import SwiftUI
import Testing
@testable import lily

/// "My packs" on My sessions: which packs are listed and what each card says, the close and the withdrawal after
/// their questions, and where "Book a session" leads.
@MainActor
struct MyPacksViewModelTests {
    private typealias Copy = AppBranding.Coaches.PlayerPacks

    private let harness = PlayerPackHarness()
    private var packs: FakePackRepository { harness.packs }

    /// The view model with the caller's packs read.
    private func makeLoaded(leadsOn: Bool = true) async -> MyPacksViewModel {
        let viewModel = harness.makeMyPacksViewModel(leadsOn: leadsOn)
        await viewModel.load()
        return viewModel
    }

    /// The approved packs stand first, then the requests that wait; a pack that ended, however, and one whose
    /// standing this build cannot name are not listed.
    @Test func theSectionListsApprovedPacksThenRequestsAndLeavesOutTheEnded() async throws {
        let waiting = harness.waitingPack()
        let active = harness.activePack()
        let declined = harness.waitingPack(id: "p-declined").declining(at: .now)
        let withdrawn = harness.waitingPack(id: "p-withdrawn").cancelling(at: .now)
        let closed = harness.activePack(id: "p-closed").closing(by: .coach, at: .now)
        harness.seed(waiting, active, declined, withdrawn, closed)

        let viewModel = await makeLoaded()

        #expect(viewModel.listings.map { $0.id } == [active.id, waiting.id])
        #expect(packs.listedRoles == [.booker], "the packs the caller asked for, read once")
        await viewModel.load()
        #expect(packs.listedRoles == [.booker], "an answer that is still good is not asked for again")

        let frozen = ContractSamples.activePack.replacingOccurrences(of: #""status":"active""#, with: #""status":"frozen""#)
        let unnamed = try ContractSamples.decode(SessionPack.self, from: frozen)
        #expect(unnamed.status == .unknown("frozen") && MyPackListing(unnamed) == nil)
        #expect(MyPackListing(active) != nil && MyPackListing(closed) == nil && MyPackListing(withdrawn) == nil)
    }

    /// An approved pack says what it has left, with the share for its meter, and offers the booking and the
    /// close; a request says what was asked for and whose answer it waits for, and offers its withdrawal.
    @Test func eachCardSaysWhatItsStatusShows() throws {
        let active = try #require(MyPackListing(harness.activePack(used: 3)))
        #expect(!active.isWaiting && active.coachName == "Marta Kowalska")
        #expect(active.offerLine == AppBranding.Groups.caption(["Private lesson", CoachOffer.lengthText(minutes: 60)]))
        #expect(active.countLine == Copy.left(2, of: 5) && active.countLine == "2 of 5 left" && active.leftShare == 0.4)
        #expect(active.offersBooking && active.offersClose && !active.offersWithdraw && active.waitingLine == nil)

        let waiting = try #require(MyPackListing(harness.waitingPack()))
        #expect(waiting.isWaiting && waiting.countLine == OfferPack.fixture().termsLine && waiting.leftShare == nil)
        #expect(waiting.countLine == Copy.sessionsFor(5, price: Price(amount: 210, currencyCode: "EUR").text.unbroken))
        #expect(waiting.waitingLine == Copy.waiting(for: "Marta") && waiting.waitingLine == "Waiting for Marta")
        #expect(waiting.offersWithdraw && !waiting.offersBooking && !waiting.offersClose)
    }

    /// Every session of the pack is taken: the card says so, shows an empty meter and offers no booking; the
    /// pack can still be closed, and "Book a session" asked all the same opens nothing.
    @Test func aPackWithNothingLeftSaysSoAndOffersNoBooking() async throws {
        let spent = harness.activePack(used: 5)
        harness.seed(spent)
        let viewModel = await makeLoaded()
        let listing = try #require(viewModel.listings.first)

        #expect(listing.countLine == Copy.noneLeft && listing.countLine == "No sessions left" && listing.leftShare == 0)
        #expect(!listing.offersBooking && listing.offersClose)

        await viewModel.book(spent)
        #expect(harness.navigation.coachesPath.isEmpty && harness.coaches.fetchedIDs.isEmpty)
    }

    /// Close asks first, in words that say what closing means; "Keep pack" writes nothing; the yes closes the
    /// pack through the writer, and a closed pack leaves the section.
    @Test func closeAsksFirstAndAClosedPackLeavesTheSection() async throws {
        let active = harness.activePack()
        harness.seed(active)
        let viewModel = await makeLoaded()

        viewModel.askToClose(active)
        let question = try #require(viewModel.question)
        #expect(question == .close(active) && packs.writes.isEmpty, "nothing is written before the answer")
        #expect(question.title == Copy.closeTitle && question.message == Copy.closeMessage)
        #expect(question.confirmTitle == Copy.closePack && question.keepTitle == Copy.keepPack)
        viewModel.question = nil
        #expect(packs.writes.isEmpty && viewModel.listings.count == 1, "kept: the pack stays")

        await viewModel.confirm(question)

        #expect(packs.writes == ["close coach-1/\(active.id)"] && harness.store.pack(id: active.id)?.status == .closed)
        #expect(viewModel.listings.isEmpty && viewModel.writing.isEmpty && harness.presentedError == nil)
    }

    /// Withdraw asks first; the yes takes the request back through the writer, and it leaves the section. A
    /// request cannot be closed, nor an approved pack withdrawn: neither is asked.
    @Test func withdrawAsksFirstAndAWithdrawnRequestLeavesTheSection() async throws {
        let waiting = harness.waitingPack()
        let active = harness.activePack()
        harness.seed(waiting, active)
        let viewModel = await makeLoaded()

        viewModel.askToClose(waiting)
        viewModel.askToWithdraw(active)
        #expect(viewModel.question == nil)

        viewModel.askToWithdraw(waiting)
        let question = try #require(viewModel.question)
        #expect(question == .withdraw(waiting), "nothing is written before the answer")
        #expect(packs.writes.isEmpty && question.title == Copy.withdrawTitle && question.message == Copy.withdrawMessage)
        #expect(question.confirmTitle == Copy.withdraw && question.keepTitle == Copy.keepRequest)

        await viewModel.confirm(question)

        #expect(packs.writes == ["cancel coach-1/\(waiting.id)"] && harness.store.pack(id: waiting.id)?.status == .cancelled)
        #expect(viewModel.listings.map { $0.id } == [active.id] && harness.presentedError == nil)
    }

    /// A close the backend refuses is reported by the writer, and the card stays as the store has it.
    @Test func aRefusedCloseIsReportedAndKeepsTheCard() async {
        let active = harness.activePack()
        harness.seed(active)
        let viewModel = await makeLoaded()
        packs.writeError = AppError.packActionFailed

        await viewModel.confirm(.close(active))

        #expect(harness.presentedError == .packActionFailed && viewModel.listings.map { $0.id } == [active.id])
        #expect(viewModel.writing.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .debug, mentioning: "Pack \(active.id) was not changed") == 1)
    }

    /// "Book a session" reads the pack's coach and pushes their schedule on the tab's path, opened on the
    /// pack's offer; a coach the session's cache holds costs no read.
    @Test func bookASessionOpensTheCoachsScheduleOnThePacksOffer() async {
        let active = harness.activePack()
        harness.seed(active)
        let viewModel = await makeLoaded()

        await viewModel.book(active)

        let schedule = CoachScheduleDestination(coach: harness.coach, offerID: PlayerPackHarness.lesson.id)
        #expect(harness.navigation.coachesPath == NavigationPath([schedule]))
        #expect(harness.coaches.fetchedIDs == ["coach-1"] && harness.cache.coach(id: "coach-1") == harness.coach)
        #expect(viewModel.opening == nil && harness.presentedError == nil)

        await viewModel.book(active)
        #expect(harness.coaches.fetchedIDs == ["coach-1"], "the coach is in the session's cache by now")
        #expect(harness.navigation.coachesPath.count == 2)
    }

    /// A second tap while the coach is being read opens nothing more.
    @Test func aSecondTapWhileTheCoachIsReadOpensNothingMore() async {
        let active = harness.activePack()
        harness.seed(active)
        let viewModel = await makeLoaded()
        harness.coaches.coachHold.isEnabled = true
        let first = Task { await viewModel.book(active) }
        await settle { harness.coaches.coachHold.isHolding }
        #expect(viewModel.opening == active.id)

        await viewModel.book(active)
        harness.coaches.coachHold.release()
        await first.value

        #expect(harness.coaches.fetchedIDs == ["coach-1"] && harness.navigation.coachesPath.count == 1)
    }

    /// A coach who takes no bookings any more gets their page, which says so. A read that fails is reported
    /// and opens nothing; a coach who is gone also tells the lists, since their packs went with them.
    @Test func aPausedCoachGetsTheirPageAndAFailedReadOpensNothing() async {
        let active = harness.activePack()
        harness.seed(active)
        let viewModel = await makeLoaded()
        let paused = Coach.fixture(offers: [PlayerPackHarness.lesson], listed: false)
        harness.coaches.coaches = [paused.id: paused]

        await viewModel.book(active)
        #expect(harness.navigation.coachesPath == NavigationPath([CoachDestination(coach: paused)]))

        harness.navigation.popCoachesToRoot()
        harness.cache.remove(id: paused.id)
        harness.coaches.coachError = .network
        await viewModel.book(active)
        #expect(harness.presentedError == .network && harness.navigation.coachesPath.isEmpty && harness.changes.version == 0)

        harness.coaches.coachError = .coachNotFound
        await viewModel.book(active)
        #expect(harness.presentedError == .coachNotFound && harness.navigation.coachesPath.isEmpty)
        #expect(harness.changes.version == 1 && viewModel.opening == nil)
    }

    /// A caller who signed out while the coach was read is led nowhere, and a list without ways out opens
    /// nothing at all.
    @Test func aCallerWhoLeftAndAListThatLeadsNowhereOpenNothing() async {
        let active = harness.activePack()
        harness.seed(active)
        let viewModel = await makeLoaded()
        harness.coaches.coachHold.isEnabled = true
        let book = Task { await viewModel.book(active) }
        await settle { harness.coaches.coachHold.isHolding }
        harness.identity.currentUserID = nil
        harness.coaches.coachHold.release()
        await book.value
        #expect(harness.navigation.coachesPath.isEmpty && harness.cache.coach(id: "coach-1") == nil)

        harness.identity.currentUserID = TestFixtures.user.id
        await harness.makeMyPacksViewModel(leadsOn: false).book(active)
        #expect(harness.navigation.coachesPath.isEmpty && harness.coaches.fetchedIDs == ["coach-1"])
    }

    /// The pane's state is the sessions' while there are sessions; without any, packs to list are content, and
    /// packs still awaited keep the pane waiting, so the empty state never stands over a pack about to arrive.
    @Test func thePaneWaitsForThePacksBeforeItSaysThereAreNoSessions() async {
        harness.seed(harness.waitingPack())
        let viewModel = harness.makeMyPacksViewModel()

        #expect(viewModel.paneState(over: .empty) == .loading && viewModel.paneState(over: .loading) == .loading)
        #expect(viewModel.paneState(over: .content) == .content && viewModel.paneState(over: .failed) == .failed)

        await viewModel.load()
        #expect(viewModel.paneState(over: .empty) == .content, "a pack alone is something to show")

        packs.stored = [:]
        await harness.store.reload(as: .booker)
        #expect(viewModel.paneState(over: .empty) == .empty && viewModel.listings.isEmpty)
    }
}
