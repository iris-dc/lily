import SwiftUI

/// A mask that lets a scrolling list fade out at its bottom edge, into the bar pinned under it, instead of being cut
/// in a line there.
struct BottomEdgeFade: View {
    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: DesignTokens.Layout.pinnedBarFadeHeight)
        }
    }
}

/// The top of a mask for a form that scrolls in a sheet: nothing shows in the band the sheet's grabber stands in,
/// and the rows fade out under it instead of running on beneath the grabber. At rest the form begins where the
/// fade ends, so nothing of it is dimmed.
struct SheetTopFade: View {
    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: DesignTokens.Layout.sheetGrabberRoom)
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                .frame(height: DesignTokens.Layout.sheetTopFadeHeight)
        }
    }
}
