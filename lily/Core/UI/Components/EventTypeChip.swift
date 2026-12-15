import SwiftUI

/// Badge naming an event's type on cards and the detail screen: the sport's mark (`AvatarCircle` with the sport tint,
/// the one mark of a type that is shown rather than picked) at the chip's size, the name in ink, on glass tinted
/// maroon so the badge belongs to the app's red.
struct EventTypeChip: View {
    let type: EventType
    @ScaledMetric(relativeTo: .footnote) private var markSize = DesignTokens.Layout.chipMarkSize

    var body: some View {
        Label {
            Text(type.displayName)
                .foregroundStyle(Color.lilyInk)
        } icon: {
            AvatarCircle(systemImage: type.symbolName, size: markSize, tint: .sport)
        }
        .lilyChip(LilyTheme.tintedGlass(Color.lilyAccentDeep.opacity(DesignTokens.Opacity.sportGlassTint)))
    }
}
