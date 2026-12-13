import SwiftUI

extension AppNavigation {
    /// Pops the page on top of the Coaches stack while the path still is `standing`, the path as it stood with
    /// that page on top: a path's entries cannot be read back, and a path that moved on since (the caller went
    /// back, a landing took the stack) is left as it is. Answers whether the page was popped.
    @discardableResult
    func popCoaches(from standing: NavigationPath) -> Bool {
        guard !standing.isEmpty, coachesPath == standing else { return false }
        coachesPath.removeLast()
        return true
    }
}
