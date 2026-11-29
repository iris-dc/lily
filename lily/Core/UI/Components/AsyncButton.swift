import SwiftUI

/// A button whose action is asynchronous; disabled without one. It keeps its look while the request runs, with no
/// spinner and no dimming: the view model ignores a second tap, and the screen changes when the answer lands. The
/// caller applies the button style, which also sets the width and height.
struct AsyncButton<Label: View>: View {
    let action: (() async -> Void)?
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button {
            Task { await action?() }
        } label: {
            label()
        }
        .disabled(action == nil)
    }
}

extension AsyncButton where Label == Text {
    init(_ title: String, action: (() async -> Void)? = nil) {
        self.init(action: action) { Text(title) }
    }

    /// A write that answers whether it went through; `onSuccess` runs then (a sheet closing itself, for example).
    init(_ title: String, write: @escaping () async -> Bool, onSuccess: @escaping () -> Void) {
        self.init(title) {
            if await write() {
                onSuccess()
            }
        }
    }
}
