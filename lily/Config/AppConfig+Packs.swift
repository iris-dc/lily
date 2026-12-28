import Foundation

/// Session packs: several sessions of one offer agreed at one price. The limits mirror the backend's, so an offer's
/// packs and a pack request that pass here never earn a 400, and the mock judges by the same numbers.
nonisolated extension AppConfig.Coaches {
    /// The packs one offer may list.
    static let packsPerOffer = 3
    /// The sessions a pack may hold.
    static let packSessionsRange = 2...20
    /// The pack requests one person may have waiting for an answer at once.
    static let pendingPacksLimit = 3
    /// The pack requests one person may make within a day, whatever became of them: a withdrawal gives none back.
    static let maxPackRequestsPerDay = 5
    /// The sizes a new pack row proposes in the offer's editor, the first one the offer does not list yet.
    static let suggestedPackSessions = [5, 10, 20]
    /// A saving is worded in whole percent of the sessions' price one by one.
    static let percentScale: Decimal = 100
}

nonisolated extension AppConfig.API {
    /// A path the backend does not serve. With a code the app knows, the thing asked for is not there; without
    /// one, the route itself is not, as on a backend that has no packs yet.
    static let notFoundStatus = 404
    /// A path the backend serves for another method alone. A read answered so is of a route that is not there
    /// yet, as the pending invites' on a backend that takes only the send on that path.
    static let methodNotAllowedStatus = 405
}

nonisolated extension AppConfig.API.Paths {
    /// `GET ?role=booker|coach`: the caller's packs on one side.
    static let myPacks = "\(me)/packs"

    /// `POST`: asks the coach for a pack.
    static func coachPacks(coachID: String) -> String {
        "\(coach(id: coachID))/packs"
    }

    /// `GET`: one pack, for its two parties.
    static func coachPack(coachID: String, id: String) -> String {
        "\(coachPacks(coachID: coachID))/\(id)"
    }

    static func coachPackApprove(coachID: String, id: String) -> String {
        "\(coachPack(coachID: coachID, id: id))/approve"
    }

    static func coachPackDecline(coachID: String, id: String) -> String {
        "\(coachPack(coachID: coachID, id: id))/decline"
    }

    static func coachPackCancel(coachID: String, id: String) -> String {
        "\(coachPack(coachID: coachID, id: id))/cancel"
    }

    static func coachPackClose(coachID: String, id: String) -> String {
        "\(coachPack(coachID: coachID, id: id))/close"
    }
}
