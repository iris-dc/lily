import Foundation

/// Identifiers of the profile photo's pages, the shared library and framing pages, a coach's photos page and the
/// photo opened full screen; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The circle on the profile root that opens the photo's page, and that page's actions.
    static let profilePhoto = "profile-photo"
    static let profilePhotoPage = "profile-photo-page"
    static let profilePhotoLibrary = "profile-photo-library"
    static let profilePhotoCamera = "profile-photo-camera"
    /// What stands where the camera would be for someone who refused it, and its way back.
    static let cameraRefused = "camera-refused"
    static let cameraRefusedCancel = "camera-refused-cancel"
    static let profilePhotoRemove = "profile-photo-remove"
    static let profilePhotoProgress = "profile-photo-progress"
    /// The framing page: the picture under the opening, and "Use photo".
    static let photoCropArea = "photo-crop-area"
    static let photoCropUse = "photo-crop-use"
    /// The library page's Add, shown when more than one picture may be picked.
    static let photoLibraryAdd = "photo-library-add"
    /// The way to a coach's photos from their profile editor, the page itself, its add tile, and a photo's tile,
    /// menu items and retry by the photo's place.
    static let coachPhotosRow = "coach-photos-row"
    static let coachPhotosPage = "coach-photos-page"
    static let coachPhotosAdd = "coach-photos-add"
    /// The add tile's two sources, where the device has a camera.
    static let coachPhotosLibrary = "coach-photos-library"
    static let coachPhotosCamera = "coach-photos-camera"
    static let coachPhotosCount = "coach-photos-count"
    static func coachPhotoTile(_ place: Int) -> String { "coach-photo-tile-\(place)" }
    static func coachPhotoRetry(_ place: Int) -> String { "coach-photo-retry-\(place)" }
    static let coachPhotoMakeCover = "coach-photo-make-cover"
    static let coachPhotoRemove = "coach-photo-remove"
    static let coachPhotoCover = "coach-photo-cover"
    /// The coach's circle while its photo can be reported, and the item a hold on it offers.
    static let coachPageAvatar = "coach-page-avatar"
    static let coachPageAvatarReport = "coach-page-avatar-report"
    /// A coach's page: the cover, a square of the strip by its place, and the photo opened full screen with its
    /// close, its menu and its report item.
    static let coachPageCover = "coach-page-cover"
    static func coachPagePhoto(_ place: Int) -> String { "coach-page-photo-\(place)" }
    static let photoViewer = "photo-viewer"
    static let photoViewerClose = "photo-viewer-close"
    static let photoViewerMenu = "photo-viewer-menu"
    static let photoViewerReport = "photo-viewer-report"
    static let photoViewerCount = "photo-viewer-count"
}
