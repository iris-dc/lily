import Foundation
import Testing
@testable import lily

/// The app's share presenter over a stage that puts nothing on screen: what it hands the stage, and the two
/// lines it logs. Log lines are pinned by count plus fragment.
@MainActor
struct SharePresenterTests {
    private let stage = FakeShareStage()
    private let logger = SpyLogger()
    private let anchor = ShareAnchor()
    private let presenter: SharePresenter

    init() {
        presenter = SharePresenter(stage: stage, logger: logger)
    }

    /// A link that is a secret, as a group chat's invite link is, named by the chat alone.
    private func makeRequest() throws -> ShareRequest {
        ShareRequest(link: try #require(URL(string: "https://api.iskra.red/join#s3cr3t-token")),
                     subject: "the invite link of group chat g-1")
    }

    /// One ask is one sheet, with the link and from where it was asked, and one line that names what is shared.
    @Test func anAskHandsTheLinkToTheStageAndSaysSoOnce() throws {
        let request = try makeRequest()

        presenter.share(request, from: anchor)

        #expect(stage.links == [request.link] && stage.anchors.count == 1)
        #expect(stage.anchors.first === anchor, "the sheet points at where it was asked for")
        #expect(logger.count(in: .ui, at: .info, mentioning: "share asked", "group chat g-1") == 1)
        #expect(logger.entries.count == 1, "a sheet that went up says nothing more")
    }

    /// A sheet the system did not take is a fault, logged with what was to be shared.
    @Test func aSheetTheSystemDidNotTakeIsLoggedAsAFault() throws {
        let request = try makeRequest()
        stage.takesSheet = false

        presenter.share(request, from: anchor)

        #expect(logger.count(in: .ui, at: .error, mentioning: "could not be presented", "group chat g-1") == 1)
        #expect(logger.entries.count == 2, "after the line that says it was asked for")
    }

    /// The link may be a secret: neither line carries it, whole or in part.
    @Test func noLineCarriesTheLink() throws {
        let request = try makeRequest()
        stage.takesSheet = false

        presenter.share(request, from: anchor)

        let leaks = logger.entries.map { $0.message }.filter { line in
            ["s3cr3t-token", "join#", "api.iskra.red"].contains { line.contains($0) }
        }
        #expect(logger.entries.count == 2 && leaks.isEmpty, "\(leaks)")
    }

    /// A request interpolated by mistake, by itself or inside a value that holds one, prints what it is named by
    /// and nothing of its link.
    @Test func aRequestPrintsItsSubjectAndNeverItsLink() throws {
        let request = try makeRequest()
        let held = CoachPageShare.link(request)

        let printed = ["\(request)", String(reflecting: request), "\(held)", String(reflecting: held), "\([request])"]

        let leaks = printed.filter { text in
            ["s3cr3t-token", "join#", "api.iskra.red"].contains { text.contains($0) }
        }
        #expect(leaks.isEmpty, "\(leaks)")
        #expect(printed.allSatisfy { $0.contains("group chat g-1") }, "each names what is shared")
    }

    /// The presenter's half of a late answer: it calls nothing a fault until the stage has answered, and then
    /// once. That the app's stage answers late, behind a presentation in flight, is `WindowShareStageTests`'.
    @Test func nothingIsCalledAFaultBeforeTheStageAnswers() throws {
        let request = try makeRequest()
        stage.holdsAnswers = true
        stage.takesSheet = false

        presenter.share(request, from: anchor)
        #expect(stage.links.count == 1 && logger.count(in: .ui, at: .error) == 0)

        stage.settle()
        #expect(logger.count(in: .ui, at: .error, mentioning: "could not be presented") == 1)
    }

    /// The presenter keeps nothing between two asks, so no tap can find it in a state left over from the last.
    @Test func everyAskGoesToTheStage() throws {
        let request = try makeRequest()
        stage.takesSheet = false
        presenter.share(request, from: anchor)
        stage.takesSheet = true

        presenter.share(request, from: anchor)
        presenter.share(request, from: anchor)

        #expect(stage.links.count == 3 && logger.count(in: .ui, at: .info, mentioning: "share asked") == 3)
        #expect(logger.count(in: .ui, at: .error) == 1, "the one the system did not take")
    }
}
