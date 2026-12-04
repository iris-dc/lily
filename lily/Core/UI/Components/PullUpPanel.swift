import SwiftUI

/// A glass panel standing on a map's bottom edge with two heights: its summary and its actions at rest, the details
/// between them once pulled up. The grabber or a drag up pulls it up; a drag down folds it, and from rest sends it
/// away. What a tap on the words does is the content's to say (`pullUpPanelTap(isExpanded:)`), so a control that is
/// disabled never passes its tap on to the panel. Where the map is too short for it (the largest type sizes),
/// everything above the actions scrolls instead of running off the screen, and only the grabber takes the drag.
struct PullUpPanel<Summary: View, Details: View, Actions: View>: View {
    @Binding var isExpanded: Bool
    let onDismiss: () -> Void
    @ViewBuilder let summary: () -> Summary
    @ViewBuilder let details: () -> Details
    @ViewBuilder let actions: () -> Actions
    @Environment(\.motion) private var motion
    @GestureState private var travel: CGFloat = 0
    /// Where a drag that sent the panel away left it, so it fades there instead of jumping back first.
    @State private var restingOffset: CGFloat = 0

    private var animation: Animation? {
        motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.normal) : nil
    }

    var body: some View {
        ViewThatFits(in: .vertical) {
            column(scrolls: false) { words }
            column(scrolls: true) {
                ScrollView { words }
                    .scrollBounceBehavior(.basedOnSize)
            }
        }
        .lilyGlass(in: .rect(cornerRadius: DesignTokens.Layout.mapPanelRadius))
        .offset(y: restingOffset + PullUpPanelDrag.offset(travel: travel, isExpanded: isExpanded))
        .animation(animation, value: isExpanded)
        .animation(animation, value: travel == 0)
    }

    /// The grabber on top, the actions at the foot, and between them what the panel says. A drag anywhere moves a
    /// panel that fits; one whose words scroll leaves the drag over them to the scrolling.
    private func column(scrolls: Bool, @ViewBuilder _ middle: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            grabber
                .simultaneousGesture(drag, isEnabled: scrolls)
            middle()
            actions()
        }
        .padding(.horizontal, DesignTokens.Spacing.lg)
        .padding(.top, DesignTokens.Spacing.sm)
        .padding(.bottom, DesignTokens.Spacing.lg)
        .contentShape(.rect(cornerRadius: DesignTokens.Layout.mapPanelRadius))
        .gesture(drag, isEnabled: !scrolls)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            summary()
            if isExpanded {
                details()
                    .transition(.opacity)
            }
        }
    }

    /// A button for those who cannot drag, and the cue that the panel can be pulled.
    private var grabber: some View {
        Button {
            isExpanded.toggle()
        } label: {
            Capsule()
                .fill(Color.lilyInk.opacity(DesignTokens.Opacity.mapPanelGrabber))
                .frame(width: DesignTokens.Layout.mapPanelGrabberWidth, height: DesignTokens.Layout.mapPanelGrabberHeight)
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.xs)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isExpanded ? AppBranding.Events.hideDetails : AppBranding.Events.showDetails)
        .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelGrabber)
    }

    /// Measured on the screen, not in the panel: the panel moves with the finger, and in its own space a finger
    /// that carries it has not travelled.
    private var drag: some Gesture {
        DragGesture(minimumDistance: DesignTokens.Layout.mapPanelDragSlop, coordinateSpace: .global)
            .updating($travel) { value, travel, _ in travel = value.translation.height }
            .onEnded { value in
                let travel = PullUpPanelDrag.settledTravel(travel: value.translation.height,
                                                           predicted: value.predictedEndTranslation.height)
                switch PullUpPanelDrag.outcome(travel: travel, isExpanded: isExpanded) {
                case .expand: isExpanded = true
                case .fold: isExpanded = false
                case .dismiss:
                    restingOffset = PullUpPanelDrag.offset(travel: value.translation.height, isExpanded: isExpanded)
                    onDismiss()
                case .stay: break
                }
            }
    }
}

extension View {
    /// Makes a tap on this part of a `PullUpPanel`'s words pull the panel up or fold it.
    func pullUpPanelTap(isExpanded: Binding<Bool>) -> some View {
        contentShape(.rect)
            .onTapGesture { isExpanded.wrappedValue.toggle() }
    }
}
