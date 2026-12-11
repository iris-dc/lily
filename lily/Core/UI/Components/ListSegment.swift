import SwiftUI

/// A detail's list segment: room kept before the first answer, the cards whenever there are some, else the empty or
/// the failed state the caller worded; what the answer brings fades into that room.
struct ListSegment<Content: View>: View {
    let state: ListState
    let empty: EmptyStateView
    let failed: EmptyStateView
    @ViewBuilder let content: () -> Content

    var body: some View {
        states.arrivalFade(on: state)
    }

    @ViewBuilder private var states: some View {
        switch state {
        case .loading:
            LoadingSpace().frame(maxWidth: .infinity)
        case .empty:
            empty
        case .failed:
            failed
        case .content:
            content()
        }
    }
}
