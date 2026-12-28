import UIKit
import UniformTypeIdentifiers

final class SystemPasteboard: Pasteboard {
    func copy(_ text: String) {
        UIPasteboard.general.string = text
    }

    /// The same one plain-text item `copy(_:)` writes, so it pastes wherever that does, under the two options.
    func copy(secret text: String, for lifetime: TimeInterval) {
        UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: text]],
                                      options: [.localOnly: true, .expirationDate: Date.now.addingTimeInterval(lifetime)])
    }
}
