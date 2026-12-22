import UIKit

/// Photos for views: decoded at the side a view shows them, from memory, else the disk, else the network.
protocol PhotoLoading: AnyObject {
    /// The picture when it is in memory at this side already: no work, so a row that scrolls back draws it in
    /// its first frame.
    func memoryImage(for address: URL, side: Int) -> UIImage?
    /// The picture decoded to `side` pixels on its longest side; `nil` when it cannot be had (the view keeps
    /// what stands in for it).
    func image(for address: URL, side: Int) async -> UIImage?
    /// Keeps a photo the device just uploaded under the addresses the backend gave it, so it never downloads.
    func keep(_ uploaded: PreparedPhoto, as photo: RemotePhoto) async
}
