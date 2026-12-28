import Foundation

/// The system clipboard, behind a seam so a view model can be tested without `UIPasteboard`.
protocol Pasteboard {
    func copy(_ text: String)
    /// Text that lets whoever holds it in (an invite link): it stays on this device, off the clipboard other
    /// devices share, and leaves the clipboard by itself after `lifetime`.
    func copy(secret text: String, for lifetime: TimeInterval)
}
