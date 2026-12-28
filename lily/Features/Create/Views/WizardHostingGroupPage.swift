import SwiftUI

/// The hosting-group step the event and the tournament flow share, one idea: where the thing lives. On the walk
/// exactly when the attempt may choose (the groups flag on, nothing locked by the seed, a group to host in at
/// opening); No group keeps it its own. The step owns no issues: an optional choice has nothing to refuse.
struct WizardHostingGroupPage: View {
    let wizard: any CreationWizardControlling
    let step: CreationStep
    let lockedGroup: EventGroupRef?
    let eligibleGroups: [EventGroupRef]
    /// Whether the eligible-groups read has landed; a list not read yet is not an empty one.
    let hasLoadedGroups: Bool
    @Binding var selection: EventGroupRef?
    let onCancel: () -> Void

    private typealias Copy = AppBranding.Events.Create

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: step, onCancel: onCancel) {
            groupCard
            // Keyed like the row's read-only state, so a groups change since the opening still reads explained.
            if hasLoadedGroups && eligibleGroups.isEmpty {
                Text(Copy.noEligibleGroups)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// The shared group row, which draws its own title and opens on a tap anywhere across it. It waits for
    /// nothing: the wizard reads the groups as it opens, without a request, and this step is never its first.
    private var groupCard: some View {
        GlassCard {
            HostingGroupRow(lockedGroup: lockedGroup,
                            showsNoEligibleGroups: eligibleGroups.isEmpty,
                            eligibleGroups: eligibleGroups,
                            selection: $selection)
        }
    }
}
