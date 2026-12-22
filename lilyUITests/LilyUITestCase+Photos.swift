import XCTest

/// The identifiers and titles of the photo screens, mirrored by hand from `AccessibilityIdentifiers+Photos.swift`
/// and `AppBranding+Photos.swift` (the test target cannot import the app).
enum PhotoIDs {
    static let profilePhoto = "profile-photo"
    static let profilePage = "profile-photo-page"
    static let profileLibrary = "profile-photo-library"
    static let profileRemove = "profile-photo-remove"
    static let cropArea = "photo-crop-area"
    static let cropUse = "photo-crop-use"
    static let coachRow = "coach-photos-row"
    static let coachPage = "coach-photos-page"
    static let coachAdd = "coach-photos-add"
    static let coachLibrary = "coach-photos-library"
    static let coachCount = "coach-photos-count"
    static let coachMakeCover = "coach-photo-make-cover"
    static let coachRemove = "coach-photo-remove"
    static let coachCover = "coach-photo-cover"
    static let pageCover = "coach-page-cover"
    static let viewer = "photo-viewer"
    static let viewerClose = "photo-viewer-close"
    static let viewerMenu = "photo-viewer-menu"
    static let viewerReport = "photo-viewer-report"
    static let viewerCount = "photo-viewer-count"
    static let profileMore = "profile-more"
    static let profileReport = "profile-report-photo"
    static let pageAvatar = "coach-page-avatar"
    static let pageAvatarReport = "coach-page-avatar-report"
    static let coachStepTitle = "Show how you coach"
    /// Stands in for the library's pick, so no system picker is met.
    static let standInPicker = "-mock-attachment-picker"

    static func coachTile(_ place: Int) -> String { "coach-photo-tile-\(place)" }
    static func pagePhoto(_ place: Int) -> String { "coach-page-photo-\(place)" }
}

extension LilyUITestCase {
    /// Adds a coach's photo from the library: the add tile asks which source where the device has a camera.
    @MainActor
    func addACoachPhotoFromTheLibrary() {
        let add = app.buttons[PhotoIDs.coachAdd]
        XCTAssertTrue(add.waitForExistence(timeout: 10), "a free place offers to add a photo")
        add.tap()
        let library = app.buttons[PhotoIDs.coachLibrary]
        if library.waitForExistence(timeout: 3) { library.tap() }
    }

    /// The colour an element is drawn in, on average: two stand-in pictures are told apart by it, since a tile is
    /// named by its place and not by its picture.
    @MainActor
    func averageColor(of element: XCUIElement) -> [Double] {
        let side = 16
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let image = element.screenshot().image.cgImage else { return [0, 0, 0] }
        pixels.withUnsafeMutableBytes { buffer in
            let context = CGContext(data: buffer.baseAddress,
                                    width: side,
                                    height: side,
                                    bitsPerComponent: 8,
                                    bytesPerRow: side * 4,
                                    space: CGColorSpaceCreateDeviceRGB(),
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        }
        return (0..<3).map { channel in
            let sum = stride(from: channel, to: pixels.count, by: 4).reduce(0) { $0 + Double(pixels[$1]) }
            return sum / Double(side * side)
        }
    }

    /// The element's colour once it has stopped changing: a picture that is still fading in is not sampled.
    @MainActor
    func settledColor(of element: XCUIElement) -> [Double] {
        var drawn = averageColor(of: element)
        for _ in 0..<12 {
            usleep(400_000)
            let next = averageColor(of: element)
            if distance(next, drawn) < 2 { return next }
            drawn = next
        }
        return drawn
    }

    /// How far apart two colours are, channel by channel.
    func distance(_ one: [Double], _ other: [Double]) -> Double {
        zip(one, other).reduce(0) { $0 + abs($1.0 - $1.1) }
    }

    /// Waits until `element` is drawn nearer to `picture` than to `other`: the tile now holds that picture.
    @MainActor
    func waitUntil(_ element: XCUIElement, shows picture: [Double], not other: [Double], timeout: TimeInterval = 10) -> Bool {
        for _ in 0..<Int(timeout * 2) {
            let drawn = averageColor(of: element)
            if distance(drawn, picture) < distance(drawn, other) { return true }
            usleep(500_000)
        }
        return false
    }

    /// The become-a-coach flow's photos step owes nothing: Next leads on with no photo.
    @MainActor
    func passThePhotosStep() {
        waitForWizardStep(PhotoIDs.coachStepTitle)
        tapNext()
    }
}
