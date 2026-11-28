import SwiftUI

/// Time, place, price and level, then how full it is: the facts card of the event detail, which the intro's detail
/// miniature draws too. Price only when the game costs something, level only when set.
struct EventFactsCard: View {
    let event: SportEvent

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Label(event.locationName, systemImage: DesignTokens.Symbols.location)
                if !event.isFree {
                    Label(AppBranding.Events.perPerson(event.priceText), systemImage: DesignTokens.Symbols.price)
                }
                // A level this build cannot name is left out like none: the row would read "Any level level".
                if let level = event.skillLevel?.ifKnown {
                    Label(AppBranding.Events.level(level.displayName), systemImage: DesignTokens.Symbols.level)
                }
                capacity
            }
            .labelStyle(.iconColumn)
        }
    }

    /// The sliding how-full panel; a game without a limit has no share to fill and says its count as a caption.
    @ViewBuilder private var capacity: some View {
        if event.playerLimit.hasCapacity {
            CapacityPanel(event: event)
        } else {
            Text(event.capacityText)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
        }
    }
}
