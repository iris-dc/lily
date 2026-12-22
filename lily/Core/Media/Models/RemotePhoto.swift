import Foundation

/// A stored photo as the backend names it: the photo and its small copy. An address never changes what it serves
/// (a new photo has a new address), so both are cached by address for good.
nonisolated struct RemotePhoto: Hashable, Codable, Sendable {
    let url: URL
    let thumbUrl: URL

    enum Variant: Sendable {
        case full
        case thumb
    }

    func url(_ variant: Variant) -> URL {
        switch variant {
        case .full: url
        case .thumb: thumbUrl
        }
    }
}
