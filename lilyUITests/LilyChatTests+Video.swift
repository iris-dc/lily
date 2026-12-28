import XCTest

/// A video from the composer to the player. The mock picker's "Camera" hands the bundled two-second clip over
/// without a camera (`MockMediaPreparer.videoWithoutPicker`); the export, the thumbnail and the upload are the
/// real preparer's and the mock store's.
extension LilyChatTests {
    /// The strip shows the clip, Send opens once it is exported and uploaded, the sent bubble is a video tile, and
    /// a tap opens the player, which its Close leaves for the chat.
    @MainActor
    func testAttachingAVideoSendsATileThatOpensThePlayer() {
        let strip = attachFromKickersRoom("Camera")
        let send = app.buttons["chat-send"]
        assertBecomesEnabled(send, "Send opens once the clip is exported and uploaded", timeout: 30)
        send.tap()

        let videos = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'message-attachment-video-'"))
        XCTAssertTrue(videos.firstMatch.waitForExistence(timeout: 15), "the sent message shows the video's tile")
        XCTAssertTrue(strip.waitForNonExistence(timeout: 5), "the strip goes with the send")
        videos.firstMatch.tap()

        let player = app.descendants(matching: .any)["attachment-viewer"]
        XCTAssertTrue(player.waitForExistence(timeout: 10), "a tap opens the player")
        let close = app.buttons["attachment-viewer-close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5), "which offers its way out")
        close.tap()
        XCTAssertTrue(player.waitForNonExistence(timeout: 5))
        XCTAssertTrue(videos.firstMatch.exists, "the chat is back")
    }
}
