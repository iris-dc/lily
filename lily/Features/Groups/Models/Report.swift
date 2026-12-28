import Foundation

nonisolated enum ReportReason: String, CaseIterable, Codable, Sendable {
    case spam, harassment, inappropriate, other

    var displayName: String {
        switch self {
        case .spam: AppBranding.Moderation.reasonSpam
        case .harassment: AppBranding.Moderation.reasonHarassment
        case .inappropriate: AppBranding.Moderation.reasonInappropriate
        case .other: AppBranding.Moderation.reasonOther
        }
    }
}

/// What a report is about. A group's or a tournament's report carries the room so the backend can check the
/// reporter may see the target; a tournament's room is the tournament's own id. A review of a coach is named by
/// the coach and the review together and has no room: anyone who can read the coach may report it. A person's
/// profile photo is named by the person and has no room either: whoever is shown the photo may report it. A
/// person is named by their id alone. A chat message is no target: what people write to each other is not
/// reported. The target's id doubles as the report sheet's item identity (`sheet(item:)`).
nonisolated struct ReportTarget: Hashable, Identifiable, Sendable {
    enum Kind: String, Codable, Sendable {
        case group, tournament, review, user
        case coachPhoto = "coach_photo"
        case avatar
    }

    let kind: Kind
    let id: String
    let groupID: String?

    /// Where a report's log lines go: the tournaments' category for a tournament, the coaches' for a review, the
    /// groups' for the rest.
    var logCategory: LogCategory {
        switch kind {
        case .tournament: .tournaments
        case .review, .coachPhoto: .coaches
        case .group, .avatar, .user: .groups
        }
    }

    /// A coach's review, as the backend names it: `<coachId>/<reviewId>`.
    static func review(_ review: CoachReview) -> ReportTarget {
        ReportTarget(kind: .review, id: "\(review.coachId)/\(review.id)", groupID: nil)
    }

    /// One of a coach's photos, as the backend names it: `<coachId>/<photoId>`. Like a review it has no room:
    /// anyone who can read the coach may report it.
    static func coachPhoto(_ photo: CoachPhoto, of coachID: String) -> ReportTarget {
        ReportTarget(kind: .coachPhoto, id: "\(coachID)/\(photo.id)", groupID: nil)
    }

    /// A person's profile photo, named by the person: the backend looks at the photo they show now.
    static func avatar(of userID: String) -> ReportTarget {
        ReportTarget(kind: .avatar, id: userID, groupID: nil)
    }

    /// A person, named by their id: reportable by whoever shares a room or a game with them. A profile and an
    /// invite reach people beyond that, and the backend answers their report as a person out of reach.
    static func user(_ userID: String) -> ReportTarget {
        ReportTarget(kind: .user, id: userID, groupID: nil)
    }

    static func group(id: String) -> ReportTarget {
        ReportTarget(kind: .group, id: id, groupID: id)
    }

    static func tournament(id: String) -> ReportTarget {
        ReportTarget(kind: .tournament, id: id, groupID: id)
    }
}

/// Body of `POST /api/reports`. A blank comment is omitted.
nonisolated struct ReportPayload: Encodable, Equatable, Sendable {
    let targetType: ReportTarget.Kind
    let targetId: String
    let groupId: String?
    let reason: ReportReason
    let comment: String?

    init(target: ReportTarget, reason: ReportReason, comment: String? = nil) {
        targetType = target.kind
        targetId = target.id
        groupId = target.groupID
        self.reason = reason
        self.comment = comment.nonBlankTrimmed
    }
}

/// Answer of `POST /api/reports`: the filed report's handle. A repeat on the same target answers the same one.
nonisolated struct ReportReceipt: Hashable, Codable, Sendable {
    let id: String
    let createdAt: Date
}

/// Answer of the block routes: the caller's whole block list after the change.
nonisolated struct BlockedUsers: Hashable, Codable, Sendable {
    let blockedUserIds: [String]
}
