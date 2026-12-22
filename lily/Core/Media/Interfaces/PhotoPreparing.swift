import CoreGraphics
import Foundation

/// Turns picked bytes into the two JPEG files a photo is uploaded as.
protocol PhotoPreparing {
    /// `crop` is the part to keep, in the upright picture's unit square (`nil` keeps all of it). Bytes that are no
    /// picture are `.photo(.notAPicture)`, a result over the spec's caps `.photo(.tooLarge)`; cancellation passes
    /// through.
    func prepare(_ data: Data, crop: CGRect?, spec: PhotoSpec) async throws -> PreparedPhoto
}
