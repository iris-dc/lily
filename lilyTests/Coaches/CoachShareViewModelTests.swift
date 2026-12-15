import CoreGraphics
import Foundation
import Testing
@testable import lily

/// The share sheet of a coach's page: whose page, its link, the link as a QR code drawn on the device, and Copy
/// with its moment of "Copied". Log lines are pinned by count plus fragment.
@MainActor
struct CoachShareViewModelTests {
    private let pasteboard = SpyPasteboard()
    private let logger = SpyLogger()
    private let sleep = HeldSleep()
    private let coach = Coach.fixture(id: "coach-1")

    private func makeViewModel(for coach: Coach? = nil, drawing draw: ((String) -> CGImage?)? = nil) -> CoachShareViewModel? {
        CoachShareViewModel(coach: coach ?? self.coach,
                            pasteboard: pasteboard,
                            logger: logger,
                            sleep: { [sleep] in try await sleep.sleep(for: $0) },
                            drawing: draw)
    }

    @Test func theSheetIsOfTheCoachAndTheirLink() throws {
        let viewModel = try #require(makeViewModel())

        #expect(viewModel.coachID == "coach-1" && viewModel.name == "Marta Kowalska")
        #expect(viewModel.headline == coach.headline && !viewModel.justCopied)
        #expect(viewModel.link.absoluteString == "https://iskra.red/coach/coach-1")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "coach-1", "opened") == 1)
    }

    /// The sheet's Share hands the system the sheet's own link, named in the log by the coach.
    @Test func theSheetsShareHandsOnItsLinkNamedByTheCoach() throws {
        let viewModel = try #require(makeViewModel())

        #expect(viewModel.shareRequest.link == viewModel.link && viewModel.shareRequest.subject.contains("coach-1"))
    }

    /// The code is the link's and nothing else's, drawn by the device: square, with room for every module.
    @Test func theCodeIsDrawnOnTheDeviceFromTheLink() throws {
        var drawn: [String] = []
        let stub = try #require(QRCodeImage.make(encoding: "stub"))
        let viewModel = try #require(makeViewModel { text in
            drawn.append(text)
            return stub
        })
        #expect(drawn == ["https://iskra.red/coach/coach-1"] && viewModel.code === stub)

        let realModel = try #require(makeViewModel())
        let real = try #require(realModel.code)
        let step = AppConfig.QRCodes.pixelsPerModule
        #expect(real.width == real.height && real.width.isMultiple(of: step) && real.width >= 21 * step)
        let other = try #require(QRCodeImage.make(encoding: "https://iskra.red/coach/another-coach-with-a-longer-id"))
        #expect(other.width >= real.width, "more text never takes fewer modules")
    }

    /// A device that draws no code still shares the link: the sheet shows it without one, and says so in the log.
    @Test func withoutACodeTheSheetStillSharesTheLink() throws {
        let viewModel = try #require(makeViewModel { _ in nil })

        #expect(viewModel.code == nil && viewModel.link.absoluteString.hasSuffix("/coach/coach-1"))
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "coach-1", "QR code") == 1)
    }

    /// An account that is gone and an id no link carries have nothing to share.
    @Test func aCoachWithoutALinkHasNoSheet() {
        #expect(makeViewModel(for: .fixture(id: "coach-1", deleted: true)) == nil)
        #expect(makeViewModel(for: .fixture(id: "not an id")) == nil)
        #expect(logger.entries.isEmpty && pasteboard.copied.isEmpty)
    }

    /// Copy puts the whole link on the pasteboard and says so on the button until the timer runs out; a second
    /// copy starts the moment again, and an earlier one's timer does not end it.
    @Test func copyPutsTheLinkOnThePasteboardAndConfirmsInPlace() async throws {
        let viewModel = try #require(makeViewModel())

        let early = Task { await viewModel.copy() }
        await settle(until: { sleep.held.count == 1 })
        #expect(viewModel.justCopied && pasteboard.copied == ["https://iskra.red/coach/coach-1"])
        #expect(sleep.requested == [AppConfig.AssociatedLinks.copiedDuration])

        let late = Task { await viewModel.copy() }
        await settle(until: { sleep.held.count == 2 })
        early.cancel()
        await early.value
        #expect(viewModel.justCopied, "the later copy's moment is still running")

        sleep.release()
        await late.value
        #expect(!viewModel.justCopied && pasteboard.copied.count == 2)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "coach-1", "copied") == 2)
    }

    /// The composition root makes the sheet's model for the caller's own coach, and what the root hands down
    /// for the Coaching pane's chip makes the same.
    @Test func theRootMakesTheSheetForTheCallersOwnCoach() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await dependencies.myCoach.loadIfStale()
        let own = try #require(dependencies.myCoach.coach)

        let viewModel = try #require(dependencies.makeCoachShareViewModel(for: own))
        let fromTheChip = try #require(dependencies.coachSharing.makeViewModel(for: own))

        #expect(viewModel.link == CoachShareLink(coachID: own.id).url && viewModel.code != nil)
        #expect(viewModel.name == own.displayName && fromTheChip.link == viewModel.link)
        #expect(own.meetingPoint == MockCoachFixtures.callerMeetingPoint)
        #expect(own.invitationText == MockCoachFixtures.callerInvitation)
    }
}
