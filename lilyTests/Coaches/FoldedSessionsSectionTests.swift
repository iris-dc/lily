import SwiftUI
import Testing
import UIKit
@testable import lily

/// A folding section of My sessions on a drawn page, in a column that settles on its cards as the pane's does:
/// folded, it is its heading and nothing more; a change to what it shows gives it its new room in one step,
/// so the page can be scrolled to it at once and only what is drawn moves; and a second tap that comes before
/// the first has run out leaves it folded and as tall as its heading again.
@MainActor
struct FoldedSessionsSectionTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private static let card: CGFloat = 100
    private static let screen = CGSize(width: 390, height: 844)

    private let harness = CoachHarness()
    private let clock = DateClock(start)

    /// Each height the section stood at, in the order it did, in hundredths of a point: a sum of thirds of a
    /// point is not the same number twice.
    private final class Record {
        private(set) var heights: [CGFloat] = []

        func note(_ height: CGFloat) {
            heights.append(Self.hundredths(height))
        }

        static func hundredths(_ height: CGFloat) -> CGFloat { (height * 100).rounded() }
    }

    private struct Page: View {
        let viewModel: MySessionsViewModel
        let record: Record

        var body: some View {
            let agenda = viewModel.agenda
            ScrollView {
                VStack(spacing: 0) {
                    FoldedSessionsSection(section: .past,
                                          agenda: agenda,
                                          viewModel: viewModel,
                                          reveal: { _ in },
                                          card: { _ in Color.red.frame(height: FoldedSessionsSectionTests.card) })
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { record.note($0) }
                }
                .cardsSettle(on: viewModel.foldedCards(in: agenda))
            }
        }
    }

    /// A view model whose "Past" holds `count` sessions that are over.
    private func makeViewModel(past count: Int) async -> MySessionsViewModel {
        for index in 1...count {
            let booking = Booking.fixture(id: "over-\(index)", startsAt: Self.start - TimeInterval(index) * .day)
            harness.bookings.stored[booking.id] = booking.approving(at: Self.start - 30 * .day)
        }
        let viewModel = MySessionsViewModel(store: harness.myBookings,
                                            writer: harness.writer,
                                            words: harness.words,
                                            logger: harness.logger,
                                            now: { [clock] in clock.now })
        await viewModel.reload()
        return viewModel
    }

    private func show(_ content: some View) throws -> UIWindow {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: Self.screen)
        window.rootViewController = UIHostingController(rootView: content)
        window.isHidden = false
        window.layoutIfNeeded()
        return window
    }

    private func height(of view: some View) -> CGFloat {
        UIHostingController(rootView: view).sizeThatFits(in: Self.screen).height
    }

    private var heading: CGFloat {
        height(of: FoldHeading(title: "Past", count: 2, isOpen: false, identifier: "past") {})
    }

    /// The row "Show more" and "Show less" stand in.
    private var controls: CGFloat {
        height(of: ShowMoreControls(hasMore: true,
                                    canShowLess: false,
                                    moreIdentifier: "more",
                                    lessIdentifier: "less",
                                    onMore: {},
                                    onLess: {}))
    }

    /// How tall the section stands open on `cards` cards, in the record's hundredths: the heading, a gap, the
    /// cards a gap apart, and under them a gap and the controls where there are any.
    private func open(on cards: Int, withControls: Bool = false) -> CGFloat {
        let gap = DesignTokens.Spacing.md
        let list = CGFloat(cards) * Self.card + CGFloat(cards - 1) * gap
        return Record.hundredths(heading + gap + list + (withControls ? gap + controls : 0))
    }

    private var folded: CGFloat { Record.hundredths(heading) }

    /// Waits until `holds`, three seconds at most: a settle runs on the screen's clock.
    private func wait(until holds: () -> Bool) async throws {
        for _ in 0..<300 where !holds() {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    /// The settle and a little more: whatever a change set moving has run out.
    private func settle() async throws {
        try await Task.sleep(for: .milliseconds(Int(DesignTokens.Duration.cardsSettle * 1_000) + 200))
    }

    /// Folded, the section is as tall as its heading: the list under it keeps its place and takes no room, not
    /// even the gap that stands over the cards. Opened, it is the heading, that gap, and its cards a gap apart,
    /// and it is that tall at once: no height between the two is ever laid out, the motion is in what is drawn.
    @Test func aFoldedSectionIsItsHeadingAndAnOpenedOneTakesItsRoomInOneStep() async throws {
        let viewModel = await makeViewModel(past: 2)
        #expect(viewModel.agenda.past.count == 2)
        let record = Record()
        let window = try show(Page(viewModel: viewModel, record: record))
        defer { window.isHidden = true }
        try await wait { !record.heights.isEmpty }
        #expect(record.heights == [folded], "folded: the heading alone")

        viewModel.toggle(.past)
        try await wait { record.heights.count == 2 }
        try await settle()
        #expect(record.heights == [folded, open(on: 2)], "opened: its two cards a gap under the heading, in one step")

        viewModel.toggle(.past)
        try await wait { record.heights.count == 3 }
        try await settle()
        #expect(record.heights == [folded, open(on: 2), folded], "folded again, in one step")
    }

    /// "Show more" adds a batch of cards over the controls and "Show less" takes it back, each in one step.
    @Test func showMoreAndShowLessGiveTheSectionItsRoomInOneStep() async throws {
        let batch = AppConfig.Coaches.foldedSessionsBatch
        let viewModel = await makeViewModel(past: 2 * batch)
        let record = Record()
        let window = try show(Page(viewModel: viewModel, record: record))
        defer { window.isHidden = true }
        try await wait { !record.heights.isEmpty }

        viewModel.toggle(.past)
        try await wait { record.heights.count == 2 }
        viewModel.showMore(of: .past)
        try await wait { record.heights.count == 3 }
        try await settle()
        viewModel.showLess(of: .past)
        try await wait { record.heights.count == 4 }
        try await settle()

        let first = open(on: batch, withControls: true)
        #expect(record.heights == [folded, first, open(on: 2 * batch, withControls: true), first])
    }

    /// The heading is tapped again while the section is still opening on the settle's clock: it ends folded,
    /// showing no session, and as tall as its heading, as two taps always leave it.
    @Test func aSecondTapBeforeTheFirstHasRunOutLeavesTheSectionFolded() async throws {
        let viewModel = await makeViewModel(past: 2)
        let record = Record()
        let window = try show(Page(viewModel: viewModel, record: record))
        defer { window.isHidden = true }
        try await wait { !record.heights.isEmpty }

        viewModel.toggle(.past)
        try await Task.sleep(for: .milliseconds(100))
        #expect(viewModel.fold(of: .past).isOpen && viewModel.shown(.past).count == 2, "the first tap opened it")
        viewModel.toggle(.past)
        try await wait { record.heights.count >= 3 && record.heights.last == folded }
        try await settle()

        #expect(!viewModel.fold(of: .past).isOpen && viewModel.shown(.past).isEmpty, "folded, showing no session")
        #expect(viewModel.foldedCards(in: viewModel.agenda) == [[], []], "and the column holds no card of it")
        #expect(record.heights == [folded, open(on: 2), folded], "as tall as its heading")
    }
}
