import Foundation
import UIKit

/// The system's share sheet for a link, put up by the app itself. A share control is a plain button that asks
/// here on its tap, so what goes up hangs on no view's state or identity, as it does behind SwiftUI's own
/// `ShareLink`, and a sheet the system did not take is logged instead of lost. A test hands a spy.
protocol SharePresenting {
    /// Puts the system's share sheet with `request`'s link up over whatever is on screen. `anchor` is where it
    /// was asked for.
    func share(_ request: ShareRequest, from anchor: ShareAnchor)
}

/// A link for the system's share, with the name a log line gives it.
nonisolated struct ShareRequest: Equatable, Sendable {
    let link: URL
    /// What is shared, as the log names it: ids only, never the link, which may be a secret.
    let subject: String
}

/// Prints as its subject alone, so a request interpolated into a log line by mistake, by itself or inside a value
/// that holds one, discloses no link.
nonisolated extension ShareRequest: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { subject }
    var debugDescription: String { subject }
}

/// Where on screen a share was asked for: what the sheet points at where the system shows it as a popover (a
/// regular width). A share control keeps one for its life and marks its place with it (`shareAnchor(_:)`); with
/// nothing marked, or the marked view gone, the sheet stands in the middle of the window.
final class ShareAnchor {
    weak var view: UIView?
}
