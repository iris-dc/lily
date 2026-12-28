import SwiftUI

/// The optional finish time of a game, shared by the wizard's When page and the edit form: an add affordance while
/// none is set, and the picker with a clear button once one is. The picker runs from the start to the latest time the
/// backend takes (for a game that began, from the earliest finish it takes), widened to the finish the draft holds,
/// and a start moved past a set finish is the `endsBeforeStart` issue, so the control never silently rewrites
/// either half nor shows a finish it does not hold.
/// The add affordance is a text button in ink with the accent on its plus mark alone (body-size accent text reads
/// at about 3:1 over the aurora), the shared marker below it; a set finish shows its clear button instead of a
/// marker.
struct EventFinishTimeControl<Model: EventDraftEditing>: View {
    @Bindable var viewModel: Model

    private typealias Copy = AppBranding.Events.Create

    var body: some View {
        if viewModel.draft.endsAt == nil {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Button {
                    viewModel.draft.endsAt = viewModel.draft.proposedFinish(from: viewModel.earliestFinish,
                                                                            upTo: viewModel.latestTime)
                } label: {
                    HStack(spacing: DesignTokens.Spacing.xs) {
                        Image(systemName: DesignTokens.Symbols.create)
                            .foregroundStyle(Color.lilyAccent)
                        Text(Copy.addEndsAt)
                    }
                }
                .lilyTextButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.createEndsAtAdd)
                OptionalMarker()
            }
        } else {
            HStack(spacing: DesignTokens.Spacing.sm) {
                DatePicker(Copy.endsAt, selection: endsAt, in: offered.holding(endsAt.wrappedValue))
                    .accessibilityIdentifier(AccessibilityIdentifiers.createEndsAt)
                Button {
                    viewModel.draft.endsAt = nil
                } label: {
                    Image(systemName: DesignTokens.Symbols.removeFinishTime)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .accessibilityLabel(Copy.removeEndsAt)
                .accessibilityIdentifier(AccessibilityIdentifiers.createEndsAtRemove)
            }
        }
    }

    private var offered: ClosedRange<Date> {
        viewModel.draft.finishRange(from: viewModel.earliestFinish, upTo: viewModel.latestTime)
    }

    /// The picker's non-optional binding; the fallback is never shown (the picker is gone once the finish is cleared).
    private var endsAt: Binding<Date> {
        Binding(get: { viewModel.draft.endsAt ?? viewModel.draft.startsAt },
                set: { viewModel.draft.endsAt = $0 })
    }
}
