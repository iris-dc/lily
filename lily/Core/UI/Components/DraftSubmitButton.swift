import SwiftUI

/// The submit button of a draft flow: disabled until the draft is complete, and unchanged while the request runs
/// (no spinner; a caller whose "can submit" goes false in flight passes `canSubmit || isSubmitting`, the flow's view
/// model ignores a second tap and the sheet closes on the answer). The defaults are the
/// draft sheets' toolbar look (`controlSize: nil` keeps the toolbar's own glass and size, see `DraftSheet`'s
/// toolbar); the creation wizard's bottom bar passes `.flexible` and `.large` for the full-width call-to-action
/// look with the same semantics.
struct DraftSubmitButton: View {
    let title: String
    let isEnabled: Bool
    var sizing: ButtonSizing = .fitted
    var controlSize: ControlSize?
    let action: () async -> Void

    var body: some View {
        Button(title) {
            Task { await action() }
        }
        .lilyProminentButton(sizing: sizing, controlSize: controlSize)
        .disabled(!isEnabled)
    }
}
