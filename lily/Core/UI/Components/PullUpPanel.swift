import SwiftUI

/// A glass panel standing on a map's bottom edge with two heights: its summary and its actions at rest, the details
/// between them once pulled up. The grabber or a drag up pulls it up; a drag down folds it, and from rest sends it
/// away. What a tap on the words does is the content's to say (`pullUpPanelTap(isExpanded:isEnabled:)`), so a
/// control that is disabled never passes its tap on to the panel. A panel with no details has the one height: its
/// grabber is only a mark, and a drag down sends it away. Where the map is too short for it (the largest type
/// sizes), everything above the actions scrolls instead of running off the screen, and only the grabber and the
/// actions take the drag.
struct PullUpPanel<Summary: View, Details: View, Actions: View>: View {
    @Binding var isExpanded: Bool
    /// Whether `details` draws anything. The binding may stay set over a panel that has none (a neighbour on the
    /// same spot was pulled up), so the panel judges by both.
    let hasDetails: Bool
    let onDismiss: () -> Void
    /// Set where panels stand side by side and a sideways drag pages them: the panel then reads only a drag that
    /// set off up or down. Without one every drag is the panel's.
    var axisLock: DragAxisLock?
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

    private var isUp: Bool { isExpanded && hasDetails }

    var body: some View {
        ViewThatFits(in: .vertical) {
            column(scrolls: false) { words }
            column(scrolls: true) {
                ScrollView { words }
                    .scrollBounceBehavior(.basedOnSize)
            }
        }
        .lilyGlass(in: .rect(cornerRadius: DesignTokens.Layout.mapPanelRadius))
        .offset(y: restingOffset + PullUpPanelDrag.offset(travel: travel, isExpanded: isUp))
        .animation(animation, value: isUp)
        .animation(animation, value: travel == 0)
    }

    /// The grabber on top, the actions at the foot, and between them what the panel says. A drag anywhere moves a
    /// panel that fits; one whose words scroll leaves the drag over them to the scrolling. Where the drag is the
    /// panel's it comes before the panel's own controls: one that sets off on a button moves the panel, or pages
    /// it, and presses nothing.
    private func column(scrolls: Bool, @ViewBuilder _ middle: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            grabber
                .highPriorityGesture(drag, isEnabled: scrolls)
            middle()
            actions()
                .highPriorityGesture(drag, isEnabled: scrolls)
        }
        .padding(.horizontal, DesignTokens.Spacing.lg)
        .padding(.top, DesignTokens.Spacing.sm)
        .padding(.bottom, DesignTokens.Spacing.lg)
        .contentShape(.rect(cornerRadius: DesignTokens.Layout.mapPanelRadius))
        .highPriorityGesture(drag, isEnabled: !scrolls)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            summary()
            if isUp {
                details()
                    .transition(.opacity)
            }
        }
    }

    /// A button for those who cannot drag, and the cue that the panel can be pulled; with nothing to pull up, the
    /// cue alone, for the drag that sends the panel away.
    @ViewBuilder private var grabber: some View {
        if hasDetails {
            Button {
                isExpanded.toggle()
            } label: {
                grabberMark
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isExpanded ? AppBranding.Events.hideDetails : AppBranding.Events.showDetails)
            .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelGrabber)
        } else {
            grabberMark
                .accessibilityHidden(true)
        }
    }

    private var grabberMark: some View {
        Capsule()
            .fill(Color.lilyInk.opacity(DesignTokens.Opacity.mapPanelGrabber))
            .frame(width: DesignTokens.Layout.mapPanelGrabberWidth, height: DesignTokens.Layout.mapPanelGrabberHeight)
            .frame(maxWidth: .infinity)
            .padding(.vertical, DesignTokens.Spacing.xs)
            .contentShape(.rect)
    }

    /// Measured on the screen, not in the panel: the panel moves with the finger, and in its own space a finger
    /// that carries it has not travelled.
    private var drag: some Gesture {
        DragGesture(minimumDistance: DesignTokens.Layout.mapPanelDragSlop, coordinateSpace: .global)
            .updating($travel) { value, travel, _ in
                travel = reads(value) ? value.translation.height : 0
            }
            .onEnded { value in
                guard reads(value) else { return }
                let travel = PullUpPanelDrag.settledTravel(travel: value.translation.height,
                                                           predicted: value.predictedEndTranslation.height)
                switch PullUpPanelDrag.outcome(travel: travel, isExpanded: isUp) {
                case .expand: if hasDetails { isExpanded = true }
                case .fold: isExpanded = false
                case .dismiss:
                    restingOffset = PullUpPanelDrag.offset(travel: value.translation.height, isExpanded: isUp)
                    onDismiss()
                case .stay: break
                }
            }
    }
}

extension PullUpPanel {
    /// Whether the drag is the panel's to read.
    private func reads(_ value: DragGesture.Value) -> Bool {
        axisLock.map { $0.axis(of: value) == .vertical } ?? true
    }
}

extension View {
    /// Makes a tap on this part of a `PullUpPanel`'s words pull the panel up or fold it, while it has details to show.
    func pullUpPanelTap(isExpanded: Binding<Bool>, isEnabled: Bool = true) -> some View {
        contentShape(.rect)
            .gesture(TapGesture().onEnded { isExpanded.wrappedValue.toggle() }, isEnabled: isEnabled)
    }
}
