import SwiftUI
import Testing
import UIKit
@testable import lily

/// `cardsSettle(on:over:)` on a drawn page: a column that grows shorter, whatever shortens it, keeps what the
/// page needs for that layout and gives it up along the settle, so the page glides to its new end and rests on
/// no empty room; where nothing may move it keeps nothing, and the page cuts there.
@MainActor
struct CardsSettleTests {
    /// What the page did, in the order it did it.
    private final class Record {
        /// Each height the column stood at.
        var heights: [CGFloat] = []
        /// Each distance from the column's top to the foot of the scroll view, in whole points.
        var reaches: [CGFloat] = []
    }

    /// The page as the test changes it: how tall its list is and which cards the list holds.
    @Observable
    final class Page {
        var list: CGFloat = 1_300
        var cards = 0
    }

    private struct SettlingPage: View {
        let page: Page
        let record: Record
        var atItsEnd = false

        static let screen: CGFloat = 600
        static let foot: CGFloat = 32

        var body: some View {
            // Lower than the window and clear of its bars, so the scroll view is as high as it is laid out.
            ScrollView {
                Color.red
                    .frame(height: page.list)
                    .cardsSettle(on: page.cards, over: Self.foot)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { record.heights.append($0) }
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        (proxy.bounds(of: .scrollView)?.maxY ?? 0).rounded(.up)
                    } action: { record.reaches.append($0) }
                    .padding(.bottom, Self.foot)
            }
            .defaultScrollAnchor(atItsEnd ? .bottom : .top, for: .initialOffset)
            .frame(width: 390, height: Self.screen)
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

    /// Waits until `holds`, three seconds at most: a settle runs on the screen's clock.
    private func wait(until holds: () -> Bool) async throws {
        for _ in 0..<300 where !holds() {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    private func isBetween(_ low: CGFloat, _ high: CGFloat) -> (CGFloat) -> Bool {
        { $0 > low && $0 < high }
    }

    /// "Show less" at the page's end: the list is shorter and its cards are the ones they were. The column is
    /// given up along the settle and the page follows it down, step by step, to rest with the column's foot
    /// over the room the page keeps under it: the page's own end, and no empty room.
    @Test func aShorterListAtThePagesEndLetsThePageGlideToItsNewEnd() async throws {
        let (page, record) = (Page(), Record())
        let window = try show(SettlingPage(page: page, record: record, atItsEnd: true))
        defer { window.isHidden = true }
        try await wait { record.reaches.last == 1_332 }
        #expect(record.reaches.last == 1_332, "the page stands at its end")

        page.list = 1_000
        try await wait { record.heights.last == 1_000 && record.reaches.last == 1_032 }
        #expect(record.heights.last == 1_000, "at rest the column is as tall as its list")
        #expect(record.reaches.last == 1_032, "and the page stands at its new end")
        #expect(record.heights.filter(isBetween(1_000, 1_300)).count >= 2, "given up along the settle: \(record.heights)")
        #expect(record.reaches.filter(isBetween(1_032, 1_332)).count >= 2, "the page glides: \(record.reaches)")
        #expect(record.heights == record.heights.sorted(by: >), "never taller again on the way")
    }

    /// Mid-page the column keeps only what the page needs: from its top to the screen's foot, less the room the
    /// page keeps under it. That is the first height it stands at, and the page does not move.
    @Test func midPageTheColumnKeepsWhatThePageNeedsAndNoMore() async throws {
        let (page, record) = (Page(), Record())
        let window = try show(SettlingPage(page: page, record: record))
        defer { window.isHidden = true }
        try await wait { record.reaches.last == SettlingPage.screen }

        page.list = 300
        try await wait { record.heights.last == 300 }
        let kept = SettlingPage.screen - SettlingPage.foot
        #expect(Array(record.heights.prefix(2)) == [1_300, kept], "what the page needs, at once: \(record.heights)")
        #expect(record.heights.last == 300, "then given up")
        #expect(record.reaches == [SettlingPage.screen], "the page stays at its top")
    }

    /// The list changes again while the column is on its way: the second change must not stop it where it had
    /// got to.
    @Test func aSecondChangeWithinTheSettleStillEndsAtTheList() async throws {
        let (page, record) = (Page(), Record())
        let window = try show(SettlingPage(page: page, record: record, atItsEnd: true))
        defer { window.isHidden = true }
        try await wait { record.reaches.last == 1_332 }

        page.list = 1_000
        page.cards = 1
        try await wait { record.heights.contains(where: isBetween(1_000, 1_300)) }
        page.list = 800
        page.cards = 2
        try await wait { record.heights.last == 800 && record.reaches.last == 832 }
        #expect(record.heights.last == 800, "the column ends as tall as its list: \(record.heights)")
        #expect(record.reaches.last == 832, "and the page at its end")
    }

    /// Where nothing may move the column keeps nothing: the list is shorter in one step and the page cuts to
    /// its new end with it, never standing on empty room.
    @Test func whereNothingMayMoveThePageCutsToItsNewEnd() async throws {
        let (page, record) = (Page(), Record())
        let still = SettlingPage(page: page, record: record, atItsEnd: true).environment(\.motion, .reduced)
        let window = try show(still)
        defer { window.isHidden = true }
        try await wait { record.reaches.last == 1_332 }

        page.list = 1_000
        try await wait { record.reaches.last == 1_032 }
        #expect(record.heights == [1_300, 1_000], "one step")
        #expect(record.reaches == [1_332, 1_032], "and the page at its new end with it")
    }
}
