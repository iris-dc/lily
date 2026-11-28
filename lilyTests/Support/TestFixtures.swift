import Foundation
@testable import lily

/// Shared test data: one user, their session and credentials.
enum TestFixtures {
    static let user = AuthUser(id: "u-1", email: "test@example.com")
    /// The name the backend shows for `user` in the fixtures (host, owner, organiser, entry member).
    static let displayName = "Test Person"
    static let session = AuthSession(user: user)
    static let credentials = EmailCredentials(email: "jane.doe@example.com", password: "correct-horse")
    /// 08:25:07 UTC on 2027-01-15, off the hour, so the next full hour the create forms round to
    /// (`Calendar.nextFullHour`) is unambiguous.
    static let offTheHour = Date(timeIntervalSince1970: 1_800_000_000 + 25 * 60 + 7)
    /// Munich: far enough from `AppConfig.Location.mockCenter` that a move there rounds differently at any precision.
    static let elsewhere = Coordinate(latitude: 48.1374, longitude: 11.5755)
    /// Laurel's `CreateEventRequest.UUID_PATTERN`, copied so the contract tests prove a `clientEventId` it accepts.
    static let backendEventIdPattern = "^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$"

    static func isBackendEventId(_ id: String) -> Bool {
        id.range(of: backendEventIdPattern, options: .regularExpression) != nil
    }
}

extension SportEvent {
    /// A minimal event at the demo centre; every optional detail absent unless given, so tests state only what they test.
    static func fixture(id: String = "e",
                        title: String = "t",
                        type: EventType = .tennis,
                        capacity: Int? = 4,
                        allowsExtraParticipants: Bool = false,
                        participants: Int = 1,
                        startsAt: Date = .now.addingTimeInterval(3_600),
                        deleted: Bool? = nil,
                        hostUserId: String? = nil,
                        isJoined: Bool? = nil,
                        description: String? = nil,
                        lookingFor: String? = nil,
                        skillLevel: SkillLevel? = nil,
                        price: Price? = nil,
                        group: EventGroupRef? = nil) -> SportEvent {
        SportEvent(
            id: id,
            title: title,
            type: type,
            startsAt: startsAt,
            location: EventLocation(name: "l", coordinate: AppConfig.Location.mockCenter),
            capacity: capacity,
            allowsExtraParticipants: allowsExtraParticipants,
            participantCount: participants,
            hostName: "h",
            deleted: deleted,
            hostUserId: hostUserId,
            isJoined: isJoined,
            description: description,
            lookingFor: lookingFor,
            skillLevel: skillLevel,
            price: price,
            group: group
        )
    }
}

extension EventDraft {
    /// A draft that passes validation: the required fields set, starting `defaultStartOffset` after `now`, at the demo
    /// centre unless told otherwise (`nil` exercises the missing-coordinate paths). The id is a lower-case UUID like a
    /// real draft's, so the bodies the contract tests assert are ones the backend accepts.
    static func fixture(now: Date = .now,
                        clientId: String = "3f2504e0-4f89-11d3-9a0c-0305e82c3301",
                        coordinate: Coordinate? = AppConfig.Location.mockCenter,
                        currencyCode: String = testCurrencyCode) -> EventDraft {
        var draft = EventDraft(startsAt: now.addingTimeInterval(AppConfig.Events.Creation.defaultStartOffset),
                               currencyCode: currencyCode,
                               locale: testLocale,
                               clientId: clientId)
        draft.fillRequired(coordinate: coordinate)
        return draft
    }
}
