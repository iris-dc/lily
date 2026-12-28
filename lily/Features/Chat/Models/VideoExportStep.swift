import CoreGraphics
import Foundation

/// One preset a video may leave the device at. `frame` is the picture the preset scales a larger one down to,
/// its long side as the width; a preset that names a quality has none.
nonisolated struct VideoExportStep: Equatable, Sendable {
    let preset: String
    var frame: CGSize?

    /// Whether the preset decides the export's picture: the clip's is at least as large on both sides. Only then
    /// does the system's estimate, which is the preset's rate over the clip's length, say what the file weighs;
    /// a smaller picture is exported as it is and weighs far less.
    func scalesDown(_ picture: CGSize) -> Bool {
        guard let frame else { return false }
        return max(picture.width, picture.height) >= frame.width && min(picture.width, picture.height) >= frame.height
    }
}
