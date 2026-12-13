import Foundation

nonisolated extension AppConfig.API.Paths {
    /// `PUT`: the text the caller's coach usually sends with an approval; a body without one clears it. The limit
    /// of that text and of an approval's message is `AppConfig.Coaches.invitationLimit`.
    static let myCoachInvitation = "\(myCoach)/invitation"
}
