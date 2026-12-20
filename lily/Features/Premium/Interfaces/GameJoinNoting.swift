import Foundation

/// Who is told when the caller joined a game: Home's milestones count them.
protocol GameJoinNoting {
    func noteJoinedGame(_ eventID: String)
}
