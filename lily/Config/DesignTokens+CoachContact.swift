import SwiftUI

nonisolated extension DesignTokens.Symbols {
    /// Where exactly a coach meets people at their place, under the place's own pin.
    static let meetingPoint = "signpost.right"
}

nonisolated extension DesignTokens.Layout {
    /// A QR code at its largest, and the light margin its tile keeps around it: a scanner needs quiet room
    /// around the code.
    static let qrCodeSide: CGFloat = 220
    static let qrCodeMargin: CGFloat = 16
}
