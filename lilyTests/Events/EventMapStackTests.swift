import Foundation
import Testing
@testable import lily

/// Events on one spot of the map stack into one pin, so the one behind stays selectable.
@MainActor
struct EventMapStackTests {
    private static let berlin = AppConfig.Location.mockCenter
    private static let munich = Coordinate(latitude: 48.1374, longitude: 11.5755)

    /// A game whose id is its title in lower case, so the ids' order is the titles'.
    private func event(_ title: String, at coordinate: Coordinate) -> SportEvent {
        var draft = EventDraft(startsAt: EventDraftTests.now, clientId: title.lowercased())
        draft.fillRequired(coordinate: coordinate)
        draft.title = title
        return draft.makeEvent(hostUserId: "u-1", hostName: "Jo", coordinate: coordinate)
    }

    @Test func distinctSpotsStaySinglePinsInFeedOrder() {
        let events = [event("A", at: Self.berlin), event("B", at: Self.munich)]
        let stacks = stacked(events)

        #expect(stacks.count == 2)
        #expect(stacks.map(\.entries) == [[.event(events[0])], [.event(events[1])]])
        #expect(stacks[0].title == "A" && stacks[1].title == "B", "a single pin is labelled with its event")
    }

    /// Geocoding one typed name twice lands on identical coordinates; float jitter within about 11 m counts as the
    /// same spot too, and the stack keeps the feed's order and the shared place as its label.
    @Test func theSameSpotStacksAndIsLabelledWithThePlace() {
        let jitter = Coordinate(latitude: Self.berlin.latitude + 0.00001, longitude: Self.berlin.longitude)
        let events = [event("A", at: Self.berlin), event("B", at: Self.munich), event("C", at: jitter)]

        let stacks = stacked(events)

        #expect(stacks.count == 2)
        #expect(stacks[0].entries.map(\.title) == ["A", "C"] && stacks[1].entries.map(\.title) == ["B"])
        #expect(stacks[0].title == "Test Park", "a stack is labelled with the place the events share")
        #expect(stacks[0].coordinate == Self.berlin, "the anchor's spot is where the pin stands")
        #expect(stacks[0].id == stacked([events[0]])[0].id, "the id survives reloads")
    }

    /// Spots further apart than the radius stay their own pins.
    @Test func nearbyButDistinctSpotsDoNotStack() {
        let apart = Coordinate(latitude: Self.berlin.latitude + 0.001, longitude: Self.berlin.longitude)
        #expect(stacked([event("A", at: Self.berlin), event("B", at: apart)]).count == 2)
    }

    /// About a metre apart but either side of a fourth-decimal rounding boundary: a grid split them into two pins
    /// drawn over each other.
    @Test func spotsEitherSideOfARoundingBoundaryStack() {
        let below = Coordinate(latitude: 52.520_149, longitude: 13.405)
        let above = Coordinate(latitude: 52.520_151, longitude: 13.405)

        let stacks = stacked([event("A", at: below), event("B", at: above)])

        #expect(stacks.count == 1)
        #expect(stacks.first?.entries.map(\.title) == ["A", "B"])
    }

    /// Membership is judged against a stack's anchor, so a chain of neighbours never drifts a pin across a block.
    @Test func distanceIsMeasuredFromTheStacksAnchor() {
        let first = Coordinate(latitude: 52.52, longitude: 13.405)
        let near = Coordinate(latitude: 52.520_07, longitude: 13.405)
        let far = Coordinate(latitude: 52.520_14, longitude: 13.405)

        let stacks = stacked([event("A", at: first), event("B", at: near), event("C", at: far)])

        #expect(stacks.map { $0.entries.map(\.title) } == [["A", "B"], ["C"]])
    }

    /// Two stacks more than the radius apart whose first spots round to the same key still get distinct ids.
    @Test func stacksSharingARoundedKeyKeepDistinctIDs() {
        let one = Coordinate(latitude: 52.520_051, longitude: 13.405_051)
        let other = Coordinate(latitude: 52.520_149, longitude: 13.405_149)

        let stacks = stacked([event("A", at: one), event("B", at: other)])

        #expect(stacks.count == 2)
        #expect(Set(stacks.map(\.id)).count == 2)
    }

    /// Two games a few metres apart, either side of a rounding boundary, are one pin. A reload or a lifted filter
    /// that lists them the other way round leaves the pin's identity and place as they were, so a panel open on
    /// it stays; only the pages' order follows the feed.
    @Test func aStackKeepsItsIdentityWhenItsMembersAreReordered() {
        let first = event("A", at: Coordinate(latitude: 54.352_01, longitude: 18.646_6))
        let second = event("B", at: Coordinate(latitude: 54.352_06, longitude: 18.646_6))

        let before = stacked([first, second])
        let after = stacked([second, first])

        #expect(before.count == 1 && after.count == 1)
        #expect(before[0].id == after[0].id && before[0].coordinate == after[0].coordinate)
        #expect(before[0].entries.map(\.title) == ["A", "B"] && after[0].entries.map(\.title) == ["B", "A"])
    }

    /// A chain of spots (A near B, B near C, A not near C) is cut in the same place whichever way the feed runs.
    @Test func whichSpotsShareAPinDoesNotFollowTheFeedsOrder() {
        let chain = [event("A", at: Coordinate(latitude: 52.52, longitude: 13.405)),
                     event("B", at: Coordinate(latitude: 52.520_07, longitude: 13.405)),
                     event("C", at: Coordinate(latitude: 52.520_14, longitude: 13.405))]

        let forwards = stacked(chain)
        let backwards = stacked(chain.reversed())

        #expect(Set(forwards.map { Set($0.entries.map(\.title)) }) == [["A", "B"], ["C"]])
        #expect(Set(backwards.map { Set($0.entries.map(\.title)) }) == [["A", "B"], ["C"]])
        #expect(Set(forwards.map(\.id)) == Set(backwards.map(\.id)))
        #expect(backwards.map { $0.entries.map(\.title) } == [["C"], ["B", "A"]], "the feed's order between and within")
    }

    @Test("A game and a tournament at one venue share a pin, labelled with the place and stepped through in order")
    func aTournamentStacksWithAGame() {
        let game = event("A", at: Self.berlin)
        let cup = Tournament.fixture(id: "A", name: "Cup")
        let stacks = EventMapStack.stacks(of: [.event(game), .tournament(cup)])

        #expect(stacks.count == 1)
        #expect(stacks[0].entries == [.event(game), .tournament(cup)])
        #expect(stacks[0].title == game.locationName)
        #expect(Set(stacks[0].entries.map(\.id)).count == 2, "a game and a tournament with one id are two entries")
    }

    @Test("A tournament alone is its own pin, under its name and the trophy")
    func aTournamentAlone() {
        let cup = Tournament.fixture(name: "Cup")
        let stacks = EventMapStack.stacks(of: [.tournament(cup)])

        #expect(stacks.map(\.title) == ["Cup"])
        #expect(stacks[0].entries[0].symbolName == DesignTokens.Symbols.tournament)
        let game = event("A", at: Self.berlin)
        #expect(MapEntry.event(game).symbolName == game.type.symbolName)
    }

    private func stacked(_ events: [SportEvent]) -> [EventMapStack] {
        EventMapStack.stacks(of: events.map(MapEntry.event))
    }

    /// The panel shows the entry kept by its id while it stands on the spot, and falls back to the first.
    @Test func theShownMemberIsKeptByItsIdAndFallsBackToTheFirst() {
        let events = (0..<3).map { SportEvent.fixture(id: "e\($0)") }
        let stack = EventMapStack(id: "spot", coordinate: events[0].location.coordinate, entries: events.map(MapEntry.event))

        #expect(stack.index(ofShown: nil) == 0, "nothing chosen yet")
        #expect(stack.index(ofShown: "event:e2") == 2)
        #expect(stack.index(ofShown: "event:gone") == 0, "the chosen one has left the spot")
        #expect(stack.index(ofShown: "tournament:e2") == 0, "a tournament's id is not a game's")
    }

    /// A panel keeps the member it opened on by its id from its first frame. A filter that is lifted puts other
    /// games before it on the spot, and the page stays the game it showed, with its own join.
    @Test func thePageAPanelOpenedOnDoesNotChangeHandsWhenOthersComeBeforeIt() {
        let events = (0..<3).map { SportEvent.fixture(id: "e\($0)") }
        func spot(_ members: [SportEvent]) -> EventMapStack {
            EventMapStack(id: "spot", coordinate: events[0].location.coordinate, entries: members.map(MapEntry.event))
        }
        let narrowed = spot([events[2]])
        let whole = spot(events)

        var selection = MapPanelSelection(openingOn: narrowed)
        #expect(selection.index(in: narrowed) == 0 && selection.shownID == "event:e2")
        #expect(selection.index(in: whole) == 2, "the game it showed, now the third on the spot")

        selection.show(1, in: whole)
        #expect(selection.index(in: whole) == 1 && selection.index(in: spot([events[1], events[0]])) == 0)
        selection.show(7, in: whole)
        #expect(selection.index(in: whole) == 2, "held to the last")
        selection.show(-1, in: whole)
        #expect(selection.index(in: whole) == 0, "and to the first")
        #expect(selection.index(in: spot([events[1]])) == 0, "a member that left gives way to the first")
    }
}
