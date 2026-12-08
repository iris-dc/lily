import Foundation
import Testing
@testable import lily

/// What leaves the device: ids, types and flags, in the backend's snake_case names, and never a value that could
/// place or quote the user.
struct InteractionTests {
    private static let date = Date(timeIntervalSince1970: 1_800_000_000)
    private static let dateText = "2027-01-15T08:00:00Z"

    @Test func kindsUseTheBackendsSnakeCaseNames() {
        #expect(InteractionKind.eventViewed.rawValue == "event_viewed")
        #expect(InteractionKind.filterApplied.rawValue == "filter_applied")
        #expect(InteractionKind.presentationChanged.rawValue == "presentation_changed")
    }

    @Test func viewedCarriesTheEventIdTypeAndHostAndNothingElse() throws {
        let event = SportEvent.fixture(id: "evt_01", hostUserId: "host-1", price: Price(amount: 5, currencyCode: "EUR"))

        let encoded = try ContractSamples.jsonObject(of: Interaction.viewed(event, at: Self.date))

        let expected: [String: String] = ["kind": "event_viewed", "occurredAt": Self.dateText, "eventId": "evt_01",
                                          "eventType": "tennis", "hostUserId": "host-1"]
        #expect(encoded as NSDictionary == expected as NSDictionary)
    }

    @Test func aFixtureWithoutAHostLeavesTheHostOut() throws {
        let encoded = try ContractSamples.jsonObject(of: Interaction.viewed(.fixture(id: "evt_02"), at: Self.date))

        #expect(Set(encoded.keys) == ["kind", "occurredAt", "eventId", "eventType"])
    }

    @Test func filterSummaryCarriesTheShapeNotTheValues() throws {
        var filter = EventFilter()
        filter.types = [.tennis, .football]
        filter.minAttendees = 10
        filter.timesOfDay = [.evening, .morning]
        filter.skillLevel = .advanced
        filter.dateWindow = .proposal()
        filter.openSpotsOnly = true

        let interaction = Interaction.filterApplied(filter, at: Self.date)

        let summary = try #require(interaction.filter)
        #expect(summary.types == ["football", "tennis"], "wire names in a fixed order")
        #expect(summary.maxDistanceMeters == AppConfig.Events.defaultFilterRadiusMeters)
        #expect(summary.minAttendees == 10 && summary.hasDateWindow && summary.openSpotsOnly)
        #expect(summary.timesOfDay == ["morning", "evening"], "the cases' order, not the selection's")
        #expect(summary.skillLevel == .advanced)
        let encoded = try ContractSamples.jsonObject(of: summary)
        #expect(Set(encoded.keys)
                == ["types", "maxDistanceMeters", "minAttendees", "timesOfDay", "skillLevel",
                    "hasDateWindow", "openSpotsOnly"])
        #expect(encoded["minAttendees"] as? Int == 10)
        let text = try #require(String(bytes: APIJSONCoding.makeEncoder().encode(summary), encoding: .utf8))
        #expect(!text.contains("2026"), "the window's dates stay out")
    }

    /// Laurel's `FilterSummaryDto.MAX_TYPES`: a change on one side must be repeated on the other.
    @Test func theTypeCapIsTheBackendsLiteral() {
        #expect(AppConfig.Statistics.maxFilterTypes == 48)
    }

    /// Selecting every type this build offers must never earn the 400 that drops the whole batch: the backend's
    /// cap rose to 48 with the 14 new types, so the whole known list fits and goes out untruncated — and should it
    /// ever outgrow the cap again, the summary truncates instead of failing the batch (the test below).
    @Test func aFilterWithEveryTypeFitsTheBackendsCapWhole() {
        #expect(EventType.known.count <= AppConfig.Statistics.maxFilterTypes, "the premise: the known list fits")
        var filter = EventFilter()
        filter.types = Set(EventType.known)

        let summary = FilterSummary(filter)

        #expect(summary.types == EventType.known.map(\.wireName).sorted())
    }

    /// Only unknown names can be that many; the summary keeps the first names in order instead of failing the batch.
    @Test func aFilterWiderThanTheCapSendsTheFirstNamesInOrder() throws {
        let names = (0..<(AppConfig.Statistics.maxFilterTypes + 3)).map { String(format: "zz_%02d", $0) }
        var filter = EventFilter()
        filter.types = Set(names.map { EventType.unknown($0) })

        let summary = FilterSummary(filter)

        #expect(summary.types == Array(names.prefix(AppConfig.Statistics.maxFilterTypes)))
        #expect(summary.types.count == AppConfig.Statistics.maxFilterTypes)
        let encoded = try ContractSamples.jsonObject(of: summary)
        let encodedTypes = try #require(encoded["types"] as? [String])
        #expect(encodedTypes.count == AppConfig.Statistics.maxFilterTypes)
    }

    @Test func absentCriteriaAreLeftOutRatherThanNull() throws {
        let encoded = try ContractSamples.jsonObject(of: Interaction.filterApplied(.everything, at: Self.date))

        #expect(Set(encoded.keys) == ["kind", "occurredAt", "filter"])
        let filter = try #require(encoded["filter"] as? [String: Any])
        #expect(Set(filter.keys) == ["types", "timesOfDay", "hasDateWindow", "openSpotsOnly"])
        #expect((filter["types"] as? [String])?.isEmpty == true)
    }

    @Test func presentationChangedCarriesTheWireValue() throws {
        let encoded = try ContractSamples.jsonObject(of: Interaction.presentationChanged(.map, at: Self.date))

        let expected: [String: String] = ["kind": "presentation_changed", "occurredAt": Self.dateText, "presentation": "map"]
        #expect(encoded as NSDictionary == expected as NSDictionary)
        #expect(EventsPresentation.list.wireValue == "list")
    }

    @Test func groupKindsUseTheBackendsSnakeCaseNames() {
        #expect(InteractionKind.groupViewed.rawValue == "group_viewed")
        #expect(InteractionKind.groupSearchPerformed.rawValue == "group_search_performed")
        #expect(InteractionKind.chatOpened.rawValue == "chat_opened")
    }

    @Test func groupViewedCarriesTheIdAndVisibilityAndNothingElse() throws {
        let group = SportGroup.fixture(id: "grp_01", name: "Secret Club", visibility: .private, role: .owner)

        let encoded = try ContractSamples.jsonObject(of: Interaction.groupViewed(group, at: Self.date))

        let expected: [String: String] = ["kind": "group_viewed", "occurredAt": Self.dateText,
                                          "groupId": "grp_01", "groupVisibility": "private"]
        #expect(encoded as NSDictionary == expected as NSDictionary)
    }

    /// A typed group's view feeds the caller's type preferences, so its type travels in `eventType` like a game's.
    @Test func groupViewedCarriesTheTypeWhenTheGroupHasOne() throws {
        let group = SportGroup.fixture(id: "grp_02", visibility: .public, type: .padel)

        let encoded = try ContractSamples.jsonObject(of: Interaction.groupViewed(group, at: Self.date))

        #expect(Set(encoded.keys) == ["kind", "occurredAt", "groupId", "groupVisibility", "eventType"])
        #expect(encoded["eventType"] as? String == "padel")
    }

    @Test func groupSearchCarriesTheFlagAndTheCountNeverTheText() throws {
        let search = Interaction.groupSearchPerformed(hasQuery: true, resultCount: 3, at: Self.date)
        let encoded = try ContractSamples.jsonObject(of: search)

        #expect(Set(encoded.keys) == ["kind", "occurredAt", "hasQuery", "resultCount"])
        #expect(encoded["hasQuery"] as? Bool == true)
        #expect(encoded["resultCount"] as? Int == 3)
    }

    @Test func chatOpenedCarriesTheGroupIdOnly() throws {
        let encoded = try ContractSamples.jsonObject(of: Interaction.chatOpened(groupID: "grp_01", at: Self.date))
        #expect(Set(encoded.keys) == ["kind", "occurredAt", "groupId"])
        #expect(encoded["groupId"] as? String == "grp_01")
    }

    /// Laurel's `TOURNAMENT_VIEWED` reads exactly `kind`, `occurredAt`, `tournamentId`, `tournamentFormat` and `eventType`;
    /// never the name.
    @Test func tournamentViewedCarriesTheIdTheFormatAndTheTypeAndNothingElse() throws {
        let tournament = Tournament.fixture(id: "t1", name: "Padel Open", type: .padel, format: .roundRobin)

        let encoded = try ContractSamples.jsonObject(of: Interaction.tournamentViewed(tournament, at: Self.date))

        let expected: [String: String] = ["kind": "tournament_viewed", "occurredAt": Self.dateText, "tournamentId": "t1",
                                          "tournamentFormat": "round_robin", "eventType": "padel"]
        #expect(encoded as NSDictionary == expected as NSDictionary)
    }

    /// Laurel's `COACH_VIEWED` reads exactly `kind`, `occurredAt` and `coachId`; never the name, the place or a price.
    @Test func coachViewedCarriesTheCoachIdOnly() throws {
        let encoded = try ContractSamples.jsonObject(of: Interaction.coachViewed(coachID: "coach-1", at: Self.date))

        let expected: [String: String] = ["kind": "coach_viewed", "occurredAt": Self.dateText, "coachId": "coach-1"]
        #expect(encoded as NSDictionary == expected as NSDictionary)
    }

    @Test func theBatchWrapsInteractionsAndTheReceiptDecodes() throws {
        let batch = try ContractSamples.jsonObject(
            of: InteractionBatch(interactions: [.presentationChanged(.list, at: Self.date)]))
        #expect(Set(batch.keys) == ["interactions"])
        #expect((batch["interactions"] as? [[String: Any]])?.count == 1)

        let receipt = try APIJSONCoding.makeDecoder().decode(InteractionReceipt.self, from: Data(#"{"accepted":3}"#.utf8))
        #expect(receipt == InteractionReceipt(accepted: 3))
    }
}
