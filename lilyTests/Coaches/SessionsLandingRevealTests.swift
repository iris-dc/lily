import SwiftUI
import Testing
import UIKit
@testable import lily

/// `landingShows(_:on:then:)` on a drawn page: a landing made for a request brings its section's heading to
/// the top of the page's room, once, also when the section arrives after the page; a visit that asks for
/// nothing leaves the page where it stands.
@MainActor
struct SessionsLandingRevealTests {
    /// What the page did: where the section's top stood in the scroll view's room, and each "shown".
    private final class Record {
        var tops: [CGFloat] = []
        var shown = 0
    }

    /// What the landing asks for, as the test changes it.
    @Observable
    final class Landing {
        var section: SessionsLandingSection?

        init(_ section: SessionsLandingSection?) {
            self.section = section
        }
    }

    private struct Page: View {
        let landing: Landing
        let record: Record

        static let above: CGFloat = 900

        var body: some View {
            // Lower than the window and clear of its bars, so the scroll view is as high as it is laid out.
            ScrollView {
                ScrollViewReader { page in
                    VStack(spacing: 0) {
                        Color.red.frame(height: Self.above)
                        Color.blue.frame(height: 200)
                            .landingPlace(.waiting)
                            .onGeometryChange(for: CGFloat.self) { proxy in
                                proxy.frame(in: .scrollView).minY.rounded()
                            } action: { record.tops.append($0) }
                        Color.red.frame(height: 900)
                    }
                    .landingShows(landing.section, on: page) { record.shown += 1 }
                }
            }
            .frame(width: 390, height: 600)
        }
    }

    /// Puts the page on a phone's screen.
    private func show(_ landing: Landing, _ record: Record) throws -> UIWindow {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        window.rootViewController = UIHostingController(rootView: Page(landing: landing, record: record))
        window.isHidden = false
        window.layoutIfNeeded()
        return window
    }

    /// The page stands where the section's heading is at the top of its room, the gap over it, and says so once.
    @Test func aLandingMadeForARequestBringsItsSectionToTheTop() async throws {
        let record = Record()
        let window = try show(Landing(.waiting), record)

        await settleOnScreen { record.shown == 1 && record.tops.last == DesignTokens.Spacing.md }
        try? await Task.sleep(for: .milliseconds(200))

        #expect(record.shown == 1 && record.tops.last == DesignTokens.Spacing.md)
        window.isHidden = true
    }

    /// Any other visit asks for nothing: the page stays at its top, and nothing is said.
    @Test func anOrdinaryVisitScrollsNowhere() async throws {
        let record = Record()
        let window = try show(Landing(nil), record)

        await settleOnScreen { !record.tops.isEmpty }
        try? await Task.sleep(for: .milliseconds(300))

        #expect(record.shown == 0 && record.tops.last == Page.above)
        window.isHidden = true
    }

    /// A section that arrives after the page stood is shown when it arrives, once.
    @Test func aSectionThatArrivesLaterIsShownThen() async throws {
        let record = Record()
        let landing = Landing(nil)
        let window = try show(landing, record)
        await settleOnScreen { record.tops.last == Page.above }

        landing.section = .waiting
        await settleOnScreen { record.shown == 1 && record.tops.last == DesignTokens.Spacing.md }
        landing.section = nil
        try? await Task.sleep(for: .milliseconds(200))

        #expect(record.shown == 1 && record.tops.last == DesignTokens.Spacing.md)
        window.isHidden = true
    }
}
