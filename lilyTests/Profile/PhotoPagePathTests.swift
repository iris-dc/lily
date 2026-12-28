import Testing
@testable import lily

/// Where the photo's page stands on the profile sheet's stack: a picture is framed only while the library or the
/// camera still stands over it, and what stands over it is taken off down to it. The counts are the stack's: the
/// photo's page alone is one deep here, the library over it two, the framing page in the library's place two.
struct PhotoPagePathTests {
    private func pathWithAPageOpenedFromThePhoto(at count: Int = 1) -> PhotoPagePath {
        var path = PhotoPagePath()
        path.pageOpens(at: count)
        return path
    }

    @Test func aPictureIsFramedWhileTheLibraryStillStandsOverThePhotosPage() {
        let path = pathWithAPageOpenedFromThePhoto()

        #expect(path.takesPicture(at: 2), "the library is up")
        #expect(!path.takesPicture(at: 1), "Back was tapped while the picture was read")
        #expect(!path.takesPicture(at: 0), "the photo's page went too")
    }

    @Test func whatStandsOverThePhotosPageIsTakenOffDownToIt() {
        let path = pathWithAPageOpenedFromThePhoto()

        #expect(path.pagesOver(at: 2) == 1, "the library, or the framing page in its place")
        #expect(path.pagesOver(at: 3) == 2)
        #expect(path.pagesOver(at: 1) == 0, "already on the photo's page")
        #expect(path.pagesOver(at: 0) == 0, "never more than there is")
    }

    /// The depth is taken each time a page opens, so a profile opened deeper in a stack counts from there.
    @Test func theDepthFollowsTheLastPageOpened() {
        var path = pathWithAPageOpenedFromThePhoto()
        path.pageOpens(at: 3)

        #expect(path.pageDepth == 3 && path.takesPicture(at: 4) && !path.takesPicture(at: 3))
        #expect(path.pagesOver(at: 4) == 1)
        #expect(PhotoPagePath().pageDepth == 0 && PhotoPagePath().takesPicture(at: 1))
    }
}
