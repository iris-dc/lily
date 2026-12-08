import SwiftUI

/// The shell every paged wizard shares: a `NavigationStack` over the flow's typed path whose root is its first step,
/// with every Next pushing the next one. Cancel asks before discarding a draft the user edited and closes silently
/// otherwise; close, paging back and interactive dismissal are locked while a submit is in flight (the flow takes
/// no touches then, its bar unchanged); the error popup is mounted here, and the shell dismisses itself once the
/// flow reports done. Presentation-agnostic: the presenting screen chooses cover or sheet. The shell draws the
/// flow's one `ContentScreen` aurora under the stack; the step pages render transparent content over it, so a push
/// never composites two live auroras.
struct WizardShell<Step: WizardStep, Page: View>: View {
    @Binding var path: [Step]
    /// The flow's first step, the stack's root.
    let first: Step?
    let isSubmitting: Bool
    /// Whether the user edited anything this attempt: a dirty flow asks before it is discarded.
    let isDirty: Bool
    /// The backend answered; the shell leaves.
    let isDone: Bool
    let errorCenter: ErrorCenter
    /// One entry of the path as its page; the closure it is handed asks the shell to close the flow.
    @ViewBuilder let page: (_ step: Step, _ onCancel: @escaping () -> Void) -> Page
    @State private var isConfirmingDiscard = false
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Create

    var body: some View {
        ContentScreen {
            NavigationStack(path: $path) {
                root
                    .navigationDestination(for: Step.self) { step in
                        page(step, requestClose)
                    }
            }
            // While a submit is out the whole flow takes no touches: Back and Cancel stay where they are and as
            // they look instead of leaving the bar. Whatever still gets through (the keyboard, an accessibility
            // escape) cannot lose the outcome: the close is refused and the answer lands on any step.
            .allowsHitTesting(!isSubmitting)
        }
        .tint(Color.lilyAccent)
        .errorPopup(errorCenter)
        // A dirty draft is never swiped away silently: the swipe is refused, so the discard question stays reachable
        // only through Cancel; while a submit is out its outcome must never be unknown, as on every writing sheet.
        .interactiveDismissDisabled(isSubmitting || isDirty)
        .onChange(of: isDone) {
            if isDone { dismiss() }
        }
        .alert(Copy.discardTitle, isPresented: $isConfirmingDiscard) {
            Button(Copy.discard, role: .destructive) { dismiss() }
            Button(Copy.keepEditing, role: .cancel) {}
        }
        // The alert paints its plain actions from the tint it inherits, and the accent would read as red as the
        // destructive Discard beside it: ink keeps the safe way out visibly the plain one. Inside the wizard the
        // inner accent tint still wins.
        .tint(Color.lilyInk)
    }

    @ViewBuilder private var root: some View {
        if let first {
            page(first, requestClose)
        }
    }

    private func requestClose() {
        guard !isSubmitting else { return }
        if isDirty {
            isConfirmingDiscard = true
        } else {
            dismiss()
        }
    }
}
