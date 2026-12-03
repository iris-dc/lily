import SwiftUI

extension View {
    /// On a transcript: the links in its messages open where `opener` says.
    func messageLinkOpening(_ opener: MessageLinkOpener) -> some View {
        environment(\.openURL, OpenURLAction { opener.takes($0) ? .handled : .systemAction })
    }
}
