import Foundation

nonisolated extension AppConfig.API.Paths {
    /// `PUT`: the text the caller's coach usually sends with an approval; a body without one clears it. The limit
    /// of that text and of an approval's message is `AppConfig.Coaches.invitationLimit`.
    static let myCoachInvitation = "\(myCoach)/invitation"
}

nonisolated extension AppConfig.Coaches {
    /// A first name of this many letters or fewer is its own stem where a hand-written line is searched for it
    /// (`WrittenName`); a longer one's stem is the name without its last letter.
    static let nameStemsWholeUpTo = 3
    /// How many letters an ending may add to a name's stem for the word still to be that name.
    static let nameEndingLimit = 3
}
