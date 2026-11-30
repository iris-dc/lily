import SwiftUI

/// The pinned bar at the bottom of a detail screen, mounted via `safeAreaInset(edge: .bottom)`: quiet icon actions
/// (chat, invite) leading and the primary control trailing, transparent over the content like the wizard's bar, so
/// the one thing to do is always in reach. The detail decides what stands in each slot; an uninvolved reader may get
/// the primary button alone. The primary slot holds the caller's main action: join or leave where they apply, else
/// the chat, else the invite (`DetailBarPrimary`), so a bar never ends on a lone icon. A state line ("You host this
/// event") sits above the buttons, centred on the screen whatever stands beside them.
struct DetailActionBar<Icons: View, Primary: View>: View {
    /// Why there is nothing to join or leave, or what the caller is here; `nil` for none.
    var notice: String?
    @ViewBuilder let icons: () -> Icons
    @ViewBuilder let primary: () -> Primary

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            if let notice {
                DetailBarNotice(text: notice)
                    .frame(maxWidth: .infinity)
                    .transition(.opacity)
            }
            HStack(spacing: DesignTokens.Spacing.md) {
                icons()
                primary()
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, DesignTokens.Layout.detailMargin)
        .padding(.vertical, DesignTokens.Spacing.md)
        .readableColumn()
    }
}

/// A detail's reshuffle after a write (Join turning into Leave, a People card growing a circle, a capacity panel
/// moving): one implicit animation keyed on what the subtree draws, so changed views cross-fade in place and the
/// layout slides instead of snapping; still under Reduce Motion. The bar's icon circles wear
/// `detailBarIconTransition` so they scale in and out.
private struct DetailMorph<Value: Equatable>: ViewModifier {
    let value: Value
    @Environment(\.motion) private var motion

    func body(content: Content) -> some View {
        content.animation(motion.allowsMovement ? .spring(duration: DesignTokens.Duration.normal) : nil, value: value)
    }
}

extension View {
    /// On the `DetailActionBar` and a detail's scroll content: animates the subtree whenever `value` moves (the
    /// participation, the roster, the access).
    func detailMorph(on value: some Equatable) -> some View {
        modifier(DetailMorph(value: value))
    }

    /// On a bar icon circle: arrives and leaves scaling through transparency, under the bar's one animation.
    func detailBarIconTransition() -> some View {
        transition(.scale.combined(with: .opacity))
    }
}

/// The primary's label where icon actions may crowd it (a group's bar holds three): the title with its glyph while
/// both fit on one line, then the title alone, then the glyph alone, so the capsule never wraps to two lines. The
/// button carries the title as its accessibility label, whichever form is drawn.
struct DetailBarPrimaryLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Label(title, systemImage: systemImage)
                .lineLimit(1)
            Text(title)
                .lineLimit(1)
            Image(systemName: systemImage)
        }
    }
}

/// The bar's state line ("You're in", "Invite only", "You host this event"): quiet ink on glass so it stays legible
/// over whatever scrolled under the transparent bar.
struct DetailBarNotice: View {
    let text: String

    var body: some View {
        Text(text)
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
            .lilyChip(.regular)
    }
}
