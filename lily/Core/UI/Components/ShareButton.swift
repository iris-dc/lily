import SwiftUI

extension EnvironmentValues {
    /// What puts the system's share sheet up, handed down once from the root; `nil` where nothing was handed
    /// down (a preview), and a share control there is SwiftUI's own link.
    @Entry var sharePresenter: (any SharePresenting)?
}

/// A button that hands a link to the system's share. Its tap asks the app's presenter (`\.sharePresenter`),
/// which puts the sheet up itself: the button keeps no presentation of its own, so a screen that draws again
/// under the finger loses nothing. The caller applies the button style and the identifier.
struct ShareButton<Label: View>: View {
    let request: ShareRequest
    @ViewBuilder let label: () -> Label
    @Environment(\.sharePresenter) private var presenter
    @State private var anchor = ShareAnchor()

    var body: some View {
        if let presenter {
            Button {
                presenter.share(request, from: anchor)
            } label: {
                label()
            }
            .shareAnchor(anchor)
        } else {
            ShareLink(item: request.link, label: label)
        }
    }
}
