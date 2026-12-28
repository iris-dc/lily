import SwiftUI
import Testing
import UIKit
@testable import lily

/// The shared popup's words at every text size, read off the popup as it stands in a window: a message the room
/// holds is drawn as high as it is and nothing scrolls; one the room cannot hold scrolls inside the popup, whole,
/// where it used to end in an ellipsis; at the accessibility sizes the words take the popup's width.
@MainActor
struct ErrorPopupLayoutTests {
    private static let long = ErrorMessage(title: "Email already in use",
                                           body: """
                                           There's already an account with this email. Sign in, or reset your password. \
                                           If its sign-up was never finished, the email frees up in about a day.
                                           """)
    private static let short = ErrorMessage(title: "You're offline", body: "Check your connection and try again.")

    /// The popup as its modifier mounts it: over a screen of `size`, from the top.
    private func stand(_ message: ErrorMessage, at type: DynamicTypeSize, in size: CGSize) throws -> WindowStand {
        let presented = PresentedError(id: UUID(), error: .unknown, message: message)
        let screen = Color.clear.overlay(alignment: .top) { ErrorPopupView(presented: presented) {} }
        return try WindowStand(screen.dynamicTypeSize(type), size: size)
    }

    private func scroller(in stand: WindowStand) -> UIScrollView? {
        stand.views(UIScrollView.self).first
    }

    @Test func aMessageItsRoomHoldsDoesNotScroll() async throws {
        let stand = try stand(Self.short, at: .large, in: CGSize(width: 390, height: 844))
        await drain()
        #expect(scroller(in: stand) == nil)

        let long = try self.stand(Self.long, at: .large, in: CGSize(width: 390, height: 844))
        await drain()
        #expect(scroller(in: long) == nil, "the longest message fits a phone at the default size")
    }

    /// A sheet under the keyboard at the largest size leaves the popup about a third of the screen.
    @Test func aMessageTooLongForItsRoomScrollsWholeInsteadOfBeingCut() async throws {
        let room = CGSize(width: 390, height: 320)
        let stand = try stand(Self.long, at: .accessibility5, in: room)

        await settleOnScreen(until: { (scroller(in: stand)?.contentSize.height ?? 0) > room.height })

        let words = try #require(scroller(in: stand))
        #expect(words.contentSize.height > words.bounds.height, "more words than the room: they scroll")
        #expect(words.bounds.height > 100 && words.bounds.height < room.height, "inside the room the popup has")
        #expect(words.isScrollEnabled)
    }

    /// At an accessibility size the words stand under the mark and the close button, as wide as the popup: the
    /// column between the two held about half of it.
    @Test func atTheAccessibilitySizesTheWordsTakeThePopupsWidth() async throws {
        let room = CGSize(width: 390, height: 320)
        let large = try stand(Self.long, at: .accessibility5, in: room)
        await settleOnScreen(until: { scroller(in: large) != nil })
        let wide = try #require(scroller(in: large)).bounds.width

        let between = room.width - 2 * DesignTokens.Spacing.lg - 2 * DesignTokens.Spacing.lg
        #expect(wide >= between - 1, "the popup's width less its margins and padding, \(between); the words have \(wide)")
    }

    /// Below the accessibility sizes a message its room cannot hold scrolls too, between the mark and the button.
    @Test func aCrampedRoomAtAnOrdinarySizeScrollsBetweenTheMarkAndTheButton() async throws {
        let room = CGSize(width: 320, height: 90)
        let stand = try stand(Self.long, at: .xxxLarge, in: room)

        await settleOnScreen(until: { scroller(in: stand) != nil })

        let words = try #require(scroller(in: stand))
        #expect(words.contentSize.height > words.bounds.height)
        #expect(words.bounds.width < room.width - 2 * DesignTokens.Spacing.lg - DesignTokens.Layout.controlHeight)
    }
}
