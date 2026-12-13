import Foundation
import Testing
@testable import lily

/// What the page of free starts hands back to the session's page it was pushed over, by the way back its
/// destination carries: the booking with the proposal that landed, the booking as it stands after a refusal that
/// ended the picking, or word that the booking is gone. The page shows it at once; its own read only confirms.
@MainActor
struct SessionPageHandOverTests {
    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }

    /// The page with its first read done and "New time" tapped, and the way back the destination carries.
    private func openPicker(for booking: Booking) async throws -> (page: SessionPageViewModel, back: SessionHandOver) {
        let page = harness.makeViewModel(for: booking)
        await page.loadIfStale()
        page.pickNewTime()
        let back = try #require(harness.newTimes.values.last?.handOver, "the destination carries the way back")
        return (page, back)
    }

    /// The proposal landed over there: the card stands on the session's page before any read, "New time" is
    /// no longer offered, and a read that fails right after takes neither away.
    @Test func aProposalHandedBackStandsBeforeAnyReadAndThroughAFailedOne() async throws {
        let session = harness.seed(approved: true)
        let (page, back) = try await openPicker(for: session)
        let proposed = session.proposed(by: .booker)
        repository.stored["session"] = proposed
        harness.coaches.changes.recordChange()

        back.hand(proposed)

        #expect(page.proposedTime?.part == .waits && !page.actions.contains(.newTime))
        #expect(repository.lookedUpIDs == ["session"], "nothing was read for it")

        repository.lookupError = AppError.network
        await page.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2 && harness.presentedError == .network, "the confirmation failed")
        #expect(page.proposedTime?.part == .waits && !page.actions.contains(.newTime), "what was handed back stands")
    }

    /// A read of the page sent before the hand-over answers the booking as it was: it is dropped, as one sent
    /// before a write of the page's own is.
    @Test func aReadOlderThanTheHandOverIsDropped() async throws {
        let session = harness.seed(approved: true)
        let (page, back) = try await openPicker(for: session)
        harness.coaches.changes.recordChange()
        harness.reads.hold.isEnabled = true
        let read = Task { await page.loadIfStale() }
        await settle { harness.reads.hold.isHolding }

        back.hand(session.proposed(by: .booker))
        harness.reads.hold.release()
        await read.value

        #expect(page.proposedTime?.part == .waits, "the older answer, without the proposal, did not take the page")
    }

    /// The picking ended on a refusal: the page takes the booking as it stands, here with the coach's
    /// proposal that got there first, and offers its answers at once.
    @Test func aBookingHandedBackAfterARefusalShowsHowItStands() async throws {
        let session = harness.seed(approved: true)
        let (page, back) = try await openPicker(for: session)

        back.hand(session.proposed(by: .coach))

        #expect(page.proposedTime?.part == .answers && page.answersProposal && !page.actions.contains(.newTime))
    }

    /// The booking is gone: the page says so, and the lists that still show it are told, once.
    @Test func aBookingHandedBackAsGoneSaysSo() async throws {
        let (page, back) = try await openPicker(for: harness.seed(approved: true))
        let before = harness.coaches.changes.version

        back.hand(nil)
        back.hand(nil)

        #expect(page.phase == .gone && harness.coaches.changes.version == before + 1)
        #expect(harness.presentedError == nil, "the page of starts reported the refusal; this page only says so")
    }

    /// The way back holds the page weakly: a page that is gone by then takes nothing, and nothing breaks.
    @Test func theWayBackOutlivesItsPageQuietly() throws {
        let session = harness.seed(approved: true)
        var page: SessionPageViewModel? = harness.makeViewModel(for: session)
        page?.pickNewTime()
        let back = try #require(harness.newTimes.values.last?.handOver)
        weak let released = page
        page = nil

        back.hand(session.proposed(by: .booker))

        #expect(released == nil, "the destination on the path does not keep the page alive")
    }
}
