import CoreGraphics
import Testing
@testable import lily

/// How tall a dropdown panel may stand (`DropdownPanelRoom`): it ends above the screen's foot.
struct DropdownPanelRoomTests {
    /// An iPhone 17 Pro, as measured: the window 874 pt tall, the tab bar's room 83 pt, the toolbar's button from
    /// 66 pt down and the panel's top 6 pt under that.
    @Test func thePanelEndsAGapAboveTheTabBar() throws {
        let room = try #require(DropdownPanelRoom.height(windowHeight: 874, footInset: 83, sourceTop: 66))
        let top = 66 + DesignTokens.Layout.filterPanelDrop
        #expect(top == 72)
        #expect(top + room == 874 - 83 - DesignTokens.Layout.filterPanelFootGap)
        #expect(room == 711)
    }

    @Test func aTallerFootLeavesLessRoom() throws {
        let overTheBar = try #require(DropdownPanelRoom.height(windowHeight: 874, footInset: 83, sourceTop: 66))
        let overAKeyboard = try #require(DropdownPanelRoom.height(windowHeight: 874, footInset: 336, sourceTop: 66))
        #expect(overTheBar - overAKeyboard == 253)
    }

    @Test func nothingIsSaidBeforeTheWindowIsMeasuredOrWhereNoRoomIsLeft() {
        #expect(DropdownPanelRoom.height(windowHeight: nil, footInset: 83, sourceTop: 66) == nil)
        #expect(DropdownPanelRoom.height(windowHeight: 300, footInset: 280, sourceTop: 66) == nil)
    }
}
