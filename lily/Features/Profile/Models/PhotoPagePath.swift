import Foundation

/// Where the caller's photo page stands on the profile sheet's stack, and what may still happen over it. The
/// library and the camera are pages over the photo's: a picture one of them hands over is framed only while it
/// still stands there, and a framed or refused picture takes off whatever stands over the photo's page.
nonisolated struct PhotoPagePath: Equatable, Sendable {
    /// How deep the photo's page stands: the stack's count when a page was last opened from it.
    private(set) var pageDepth = 0

    /// A page is opened from the photo's page, the top of a stack `count` deep. Taken as a page opens, never
    /// as the photo's page appears: an appearance is also what a swipe back that was called off looks like.
    mutating func pageOpens(at count: Int) {
        pageDepth = count
    }

    /// Whether a picture handed over on a stack `count` deep may be framed: only while the library or the
    /// camera still stands over the photo's page.
    func takesPicture(at count: Int) -> Bool {
        count > pageDepth
    }

    /// How many pages stand over the photo's page on a stack `count` deep.
    func pagesOver(at count: Int) -> Int {
        max(count - pageDepth, 0)
    }
}
