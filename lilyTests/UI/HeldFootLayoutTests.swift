import SwiftUI
import Testing
import UIKit
@testable import lily

/// What the held column costs the page it stands on, on a drawn page: what it holds is measured as the page
/// alone would measure it, and a page that is scrolled, which tells the column anew how far it reaches, has
/// the column give its held height up without measuring anything again.
@MainActor
struct HeldFootLayoutTests {
    /// What the page did with the list, in the order it did it.
    private final class Record {
        /// Each proposal the list was measured with.
        var proposals: [ProposedViewSize] = []
        /// Each size the list was placed at.
        var placed: [CGSize] = []
        /// Each height the column over the list stood at.
        var heights: [CGFloat] = []
    }

    /// Stands for a list of cards: narrower than the page, so a proposal made from its own width is another
    /// one than the page's, and it writes down each proposal it is measured with.
    private struct Cards: Layout {
        let record: Record
        let height: CGFloat
        static let width: CGFloat = 200

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            record.proposals.append(proposal)
            return CGSize(width: Self.width, height: height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            record.placed.append(bounds.size)
            subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
        }
    }

    /// The page as the test moves it: how tall its cards are, and how far the column is told it reaches.
    @Observable
    final class Page {
        var cards: CGFloat = 1_300
        var reach: CGFloat?
    }

    private struct HeldPage: View {
        let page: Page
        let record: Record

        var body: some View {
            ScrollView {
                HeldFootLayout(reach: page.reach) {
                    Cards(record: record, height: page.cards) { Color.red }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { record.heights.append($0) }
            }
        }
    }

    /// Puts `content` on a phone's screen.
    private func show(_ content: some View) throws -> UIWindow {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        window.rootViewController = UIHostingController(rootView: content)
        window.isHidden = false
        window.layoutIfNeeded()
        return window
    }

    /// Waits until `holds`, two seconds at most: a page places what it holds as it is drawn.
    private func wait(until holds: () -> Bool) async throws {
        for _ in 0..<200 where !holds() {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    /// The column passes the page's proposals on and places the list by the one it was placed by itself: no
    /// proposal reaches the list that the page alone would not have made, so a list is measured no more often
    /// under the column than without it.
    @Test func theListIsMeasuredAsThePageAloneWouldMeasureIt() async throws {
        let (bare, held) = (Record(), Record())
        let plain = try show(ScrollView { Cards(record: bare, height: 1_300) { Color.red } })
        defer { plain.isHidden = true }
        let window = try show(HeldPage(page: Page(), record: held))
        defer { window.isHidden = true }
        try await wait { !bare.placed.isEmpty && !held.placed.isEmpty }
        #expect(!bare.placed.isEmpty && !held.placed.isEmpty, "both pages are drawn")
        #expect(held.proposals == bare.proposals)
        #expect(held.placed == bare.placed)
    }

    /// A card leaves at the page's end: the list is measured anew, once, and the column stands as tall as it
    /// stood. Scrolled back, the page tells the column how far it reaches now, point by point: the column
    /// gives the held height up, and the list is not measured again.
    @Test func aPageScrolledBackGivesTheHeldHeightUpAndMeasuresNothingAgain() async throws {
        let (page, record) = (Page(), Record())
        page.reach = 1_504
        let window = try show(HeldPage(page: page, record: record))
        defer { window.isHidden = true }
        try await wait { !record.placed.isEmpty }
        let whole = record.proposals

        page.cards = 1_000
        try await wait { record.placed.last?.height == 1_000 }
        let shorter = record.proposals
        #expect(shorter.count > whole.count, "the shorter list is measured")
        #expect(record.heights == [1_300], "and the column stands as tall as it stood")

        for reach: CGFloat in [1_200, 1_100] {
            page.reach = reach
            try await wait { record.heights.last == reach }
        }
        #expect(record.heights == [1_300, 1_200, 1_100], "scrolled back, the held height is given up")
        #expect(record.proposals == shorter, "and nothing is measured again")
    }
}
