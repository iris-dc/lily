import SwiftUI

/// The chrome every wizard step shares: what is being created in the bar's centre on every step ("New group"), the
/// step title as the navigation title with the animated progress mark under
/// it (the plural-safe "Step n of m" stays as the mark's accessibility label), one short caption under every step
/// title (the owner's third design round, 2026-11-11), the page's fields easing in over the aurora with a reader that
/// brings the focused field into view, Cancel in the toolbar, and a transparent bottom bar carrying the one primary
/// button — Next, or the submit button on the final step — its capsule sitting directly over the content and the
/// aurora (the same round's supersession of the opaque-bar pin). On the final step a
/// stale issue an earlier step owns is named in a hint that pops back to that step. Per-step copy and identifiers
/// come from the step (`WizardStep`; the creation flow's are in `WizardStepCopy.swift`). The scaffold draws
/// transparent content only: the one aurora lives in the wizard's shell (`WizardShell`), so a push composites one
/// live aurora and grain instead of two full layers (the third round's performance pass). Generic over the step,
/// so every paged flow in this style wears the same chrome.
struct WizardStepScaffold<Step: WizardStep, Content: View>: View {
    let wizard: any WizardControlling<Step>
    let step: Step
    /// The focused field's scroll anchor; the page passes its focus value and marks the field with `.id`.
    var scrollTarget: AnyHashable?
    /// Whether the page ends above the bottom bar and fades out into it, instead of scrolling on under the bar's
    /// transparent capsule: for a page that is all content to its last row (a honeycomb of choices, a list that
    /// grows), where rows under the button would only blur through it.
    var fadesIntoBar = false
    let onCancel: () -> Void
    @ViewBuilder var content: () -> Content
    @Environment(\.motion) private var motion

    var body: some View {
        layout
            // The navigation hosting paints an opaque page background that would hide the shell's aurora; cleared
            // here, the page is truly transparent and the one aurora shows through every step.
            .containerBackground(Color.clear, for: .navigation)
            .navigationTitle(step.wizardTitle)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                WizardCancelItem(action: onCancel)
                ToolbarItem(placement: .principal) {
                    Text(step.wizardKindTitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier(AccessibilityIdentifiers.createKind)
                }
            }
    }

    /// The page over its bottom bar: an inset the content scrolls under by default; a page that fades into the bar
    /// stands above it instead, its last rows fading out where the bar begins.
    @ViewBuilder private var layout: some View {
        if fadesIntoBar {
            VStack(spacing: 0) {
                page(bottomRoom: DesignTokens.Layout.pinnedBarFadeHeight)
                    // The mask reaches under the navigation bar, where the page scrolls on; only its bottom edge fades.
                    .mask { BottomEdgeFade().ignoresSafeArea(edges: .top) }
                bottomBar
            }
        } else {
            page(bottomRoom: DesignTokens.Layout.wizardBarClearance)
                .safeAreaInset(edge: .bottom) { bottomBar }
        }
    }

    /// The scrolling page. With the keyboard up its safe area swallows the bottom bar's inset, so the content
    /// carries the bar's clearance itself and the last rows scroll clear of the transparent capsule.
    private func page(bottomRoom: CGFloat) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    WizardProgressBar(number: number, count: wizard.steps.count)
                    enteringContent
                }
                .padding(DesignTokens.Layout.screenMargin)
                .padding(.bottom, bottomRoom)
                .readableColumn()
            }
            .onChange(of: scrollTarget) { reveal(scrollTarget, in: proxy) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.createStep)
    }

    /// The caption and the page's fields ease in together on entry; the progress mark above them stays put and
    /// animates its fill instead.
    private var enteringContent: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            if let caption = step.wizardCaption {
                Text(caption)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            content()
        }
        .wizardEntrance()
    }

    private var number: Int { (wizard.steps.firstIndex(of: step) ?? 0) + 1 }

    private var isLast: Bool { wizard.steps.last == step }

    private var bottomBar: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            if isLast, let blocked = wizard.blockedEarlierStep(before: step),
               let message = wizard.blockingMessage(on: blocked) {
                blockedHint(step: blocked, message: message)
            }
            primaryButton
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .padding(.vertical, DesignTokens.Spacing.md)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var primaryButton: some View {
        if isLast {
            DraftSubmitButton(title: step.wizardSubmitTitle,
                              isEnabled: wizard.canSubmit || wizard.isSubmitting,
                              sizing: .flexible,
                              controlSize: .large) { await wizard.submit() }
                .accessibilityIdentifier(step.wizardSubmitIdentifier)
        } else {
            Button(AppBranding.Create.next) { wizard.advance(from: step) }
                .lilyProminentButton()
                .disabled(!wizard.allowsNext(from: step))
                .accessibilityIdentifier(AccessibilityIdentifiers.createNext)
        }
    }

    /// The earlier step's stale issue in the shared hint look, the step's own name under it; tapping pops back there.
    private func blockedHint(step blocked: Step, message: String) -> some View {
        Button {
            wizard.pop(to: blocked)
        } label: {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                ValidationHint(message)
                HStack(spacing: DesignTokens.Spacing.xs) {
                    Image(systemName: DesignTokens.Symbols.back)
                    Text(blocked.wizardTitle)
                }
            }
        }
        .lilyTextButton(font: LilyTheme.Fonts.caption)
    }

    private func reveal(_ target: AnyHashable?, in proxy: ScrollViewProxy) {
        guard let target else { return }
        if motion.allowsMovement {
            withAnimation { proxy.scrollTo(target, anchor: .center) }
        } else {
            proxy.scrollTo(target, anchor: .center)
        }
    }
}

/// The wizard's Cancel, shared by every step: a plain toolbar text action under the existing identifier. It keeps
/// its look while a submit is in flight: the shell takes no touches then, and the close it asks for is refused.
struct WizardCancelItem: ToolbarContent {
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(AppBranding.Forms.cancel, role: .cancel, action: action)
                .lilyToolbarTextButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.createCancel)
        }
    }
}

/// The first live issue a step owns, under its fields in the shared hint look; nothing when the page is clean.
struct WizardIssueHint: View {
    let message: String?

    var body: some View {
        if let message {
            ValidationHint(message)
                .font(LilyTheme.Fonts.caption)
        }
    }
}
