import Foundation

/// Decodes the backend's `Review` directly. One review per session, written by its booker after it ended: stars, up
/// to four quick tags and an optional text, under the author's display name as it was then. Nobody's user id comes
/// with a review: the page is read without a token, and `mine` is all that is said about who wrote it.
nonisolated struct CoachReview: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let coachId: String
    let authorName: String
    /// The author's account was deleted: `authorName` is the placeholder, and no profile opens behind it.
    let authorDeleted: Bool?
    let stars: Int
    let tags: [ReviewTag]
    let text: String?
    /// The offer of the session the review is about, as it was named at the request.
    let offerName: String
    let createdAt: Date
    /// Present, true, on the review the signed-in caller wrote; absent on everyone else's and for a guest.
    let mine: Bool?

    init(id: String,
         coachId: String,
         authorName: String,
         authorDeleted: Bool? = nil,
         stars: Int,
         tags: [ReviewTag] = [],
         text: String? = nil,
         offerName: String,
         createdAt: Date,
         mine: Bool? = nil) {
        self.id = id
        self.coachId = coachId
        self.authorName = authorName
        self.authorDeleted = authorDeleted
        self.stars = stars
        self.tags = tags
        self.text = text
        self.offerName = offerName
        self.createdAt = createdAt
        self.mine = mine
    }

    private enum CodingKeys: String, CodingKey {
        case id, coachId, authorName, authorDeleted, stars, tags, text, offerName, createdAt, mine
    }

    /// Hand-written only to read missing `tags` as none: the review's request may leave them out.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        coachId = try container.decode(String.self, forKey: .coachId)
        authorName = try container.decode(String.self, forKey: .authorName)
        authorDeleted = try container.decodeIfPresent(Bool.self, forKey: .authorDeleted)
        stars = try container.decode(Int.self, forKey: .stars)
        tags = try container.decodeIfPresent([ReviewTag].self, forKey: .tags) ?? []
        text = try container.decodeIfPresent(String.self, forKey: .text)
        offerName = try container.decode(String.self, forKey: .offerName)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        mine = try container.decodeIfPresent(Bool.self, forKey: .mine)
    }

    var isMine: Bool { mine ?? false }

    /// A review may be reported by anyone signed in but its author; `userID` is the caller's, `nil` for a guest.
    func canBeReported(by userID: String?) -> Bool {
        userID != nil && !isMine
    }

    /// The tags this build can name; one a newer backend added is left out rather than shown as a raw name.
    var shownTags: [ReviewTag] { tags.filter { !$0.isUnknown } }

    /// The mock keeps the caller's reviews marked; on the way out the mark stands only while somebody is signed in,
    /// as the backend names no review a guest's.
    func read(signedIn: Bool) -> CoachReview {
        guard isMine, !signedIn else { return self }
        return CoachReview(id: id,
                           coachId: coachId,
                           authorName: authorName,
                           authorDeleted: authorDeleted,
                           stars: stars,
                           tags: tags,
                           text: text,
                           offerName: offerName,
                           createdAt: createdAt)
    }
}

/// A quick tag on a review. A tag a newer backend sends is kept by name, so a page carrying it still decodes.
nonisolated enum ReviewTag: WireNamedKind {
    case clearExplanations
    case punctual
    case greatDrills
    case goodValue
    case friendly
    case motivating
    case unknown(String)

    /// The tags the review form offers, in its order.
    static let known: [ReviewTag] = [.clearExplanations, .punctual, .greatDrills, .goodValue, .friendly, .motivating]

    private static let clearExplanationsName = "clear_explanations"
    private static let punctualName = "punctual"
    private static let greatDrillsName = "great_drills"
    private static let goodValueName = "good_value"
    private static let friendlyName = "friendly"
    private static let motivatingName = "motivating"

    var wireName: String {
        switch self {
        case .clearExplanations: Self.clearExplanationsName
        case .punctual: Self.punctualName
        case .greatDrills: Self.greatDrillsName
        case .goodValue: Self.goodValueName
        case .friendly: Self.friendlyName
        case .motivating: Self.motivatingName
        case .unknown(let name): name
        }
    }

    var displayName: String {
        switch self {
        case .clearExplanations: AppBranding.Coaches.tagClearExplanations
        case .punctual: AppBranding.Coaches.tagPunctual
        case .greatDrills: AppBranding.Coaches.tagGreatDrills
        case .goodValue: AppBranding.Coaches.tagGoodValue
        case .friendly: AppBranding.Coaches.tagFriendly
        case .motivating: AppBranding.Coaches.tagMotivating
        case .unknown(let name): name
        }
    }
}
