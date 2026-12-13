import Foundation

nonisolated extension AppConfig.Lists {
    /// What a caller did with the ways into coaching on this device: whether they put Find's card away.
    static let coachDoorSnapshot = "coach-door"
}

nonisolated extension AppConfig.Coaches {
    /// The id of the coach a draft is drawn as before it is stored; never sent, and nothing links to it.
    static let draftPreviewID = "draft-preview"
    /// How long an ask at the door waits for the backend to say whether the caller is a coach: the flow opens
    /// by itself only for someone who has just asked.
    static let doorAskWait: Duration = .seconds(5)
}
