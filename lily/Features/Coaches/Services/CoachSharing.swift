import Foundation

/// Makes the share sheet's model for a coach's page. The Coaching pane's share chip is handed its coach and
/// nothing else, by a row that knows no composition root, so this travels to it through the environment, set
/// once on the root (`coachSharing(dependencies:)`); a screen that holds the root's dependencies asks them
/// instead.
final class CoachSharing {
    private let pasteboard: any Pasteboard
    private let logger: any Logging

    init(pasteboard: any Pasteboard, logger: any Logging) {
        self.pasteboard = pasteboard
        self.logger = logger
    }

    /// The model of one presentation of the sheet; `nil` for a coach whose page has no link to hand out.
    func makeViewModel(for coach: Coach) -> CoachShareViewModel? {
        CoachShareViewModel(coach: coach, pasteboard: pasteboard, logger: logger)
    }
}
