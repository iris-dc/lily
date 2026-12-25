import SwiftUI

/// A full control's tap room for a control that is drawn smaller than a finger: laid behind it as its background,
/// centred on it and reaching past it where it is smaller. It takes no room in the layout, so the control is laid
/// out as it is drawn. A tap in the room is the control's, and assistive technology finds the control, never the
/// room.
struct ControlTapRoom: View {
    let isEnabled: Bool
    let trigger: () -> Void

    var body: some View {
        Color.clear
            .frame(minWidth: DesignTokens.Layout.controlHeight, minHeight: DesignTokens.Layout.controlHeight)
            .contentShape(.rect)
            .onTapGesture {
                if isEnabled { trigger() }
            }
            .accessibilityHidden(true)
    }
}
