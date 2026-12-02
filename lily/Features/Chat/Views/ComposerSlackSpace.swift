import SwiftUI

/// The room `ComposerSlack` still holds, under the rows and above the end marker: it draws nothing and shrinks frame by
/// frame on the arriving row's clock. Always in the content, at no height when nothing is held, so its coming and going
/// changes no structure.
struct ComposerSlackSpace: View {
    let slack: ComposerSlack?

    var body: some View {
        TimelineView(.animation(paused: slack == nil)) { context in
            Color.clear.frame(height: slack?.height(at: context.date) ?? 0)
        }
    }
}
