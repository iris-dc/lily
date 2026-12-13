import SwiftUI
import Testing
@testable import lily

/// Which pages a stack builds: one for every entry its path holds, none for the page a stack that was replaced
/// had on top, which the new stack is asked for once, with its path empty or holding the one page a landing left
/// there. The rule alone first, then as the Coaches stack is judged through the shell's navigation.
@MainActor
struct StackPageRuleTests {
    private typealias Path = StackPageRule.Path

    private let navigation = AppNavigation()
    private let coach = AnyHashable(CoachDestination(id: "coach-1"))
    private let session = AnyHashable(SessionDestination(bookingID: "b1", role: .coach))

    private func builds(_ page: AnyHashable, on path: Path, hasStood: Bool = false) -> Bool {
        StackPageRule.builds(page, on: path, hasStood: hasStood)
    }

    /// Whether the Coaches stack, as the navigation stands, builds a page it was never asked for before.
    private func coachesStackBuilds(_ page: AnyHashable) -> Bool {
        builds(page, on: navigation.coachesPagePath)
    }

    // MARK: The rule

    @Test func aPageIsBuiltForAnEntryThePathHolds() {
        let path = Path(holdsPages: true, landing: nil)
        #expect(builds(coach, on: path))
        #expect(builds(coach, on: path, hasStood: true))
    }

    @Test func aPageThatStoodOnThePathStaysWhileItIsPopped() {
        #expect(builds(coach, on: Path(holdsPages: false, landing: nil), hasStood: true))
        #expect(builds(coach, on: Path(holdsPages: true, landing: session), hasStood: true))
    }

    @Test func aPageAskedForWithAnEmptyPathThatNeverStoodThereIsNotBuilt() {
        #expect(!builds(coach, on: Path(holdsPages: false, landing: nil)))
        #expect(!builds(session, on: Path(holdsPages: false, landing: session)), "nor a landing's, off the path")
    }

    /// The path holds the one page a landing left: that page is built, judged by value, and no other.
    @Test func whileThePathIsALandingsOnlyTheLandedPageIsBuilt() {
        let path = Path(holdsPages: true, landing: session)

        #expect(builds(session, on: path))
        #expect(builds(AnyHashable(SessionDestination(bookingID: "b1", role: .coach)), on: path))
        #expect(!builds(coach, on: path))
        #expect(!builds(AnyHashable(SessionDestination(bookingID: "b2", role: .coach)), on: path))
        #expect(!builds(AnyHashable(SessionDestination(bookingID: "b1", role: .booker)), on: path))
    }

    // MARK: The Coaches stack

    /// A landing that pushes its page in the same update: the stack that takes the old one's place is asked
    /// once for the page the old one had on top, with the path already holding the landed page. The old page
    /// is not built; the landed one is.
    @Test func afterALandingWithAPageTheOldTopPageIsNotBuiltAndTheLandedOneIs() {
        navigation.pushOnCoaches(CoachDestination(id: "coach-1"))
        #expect(coachesStackBuilds(coach), "pushed by hand, the page is built as ever")
        let stack = navigation.coachesStack

        navigation.showCoaches(.coaching, pushing: SessionDestination(bookingID: "b1", role: .coach))

        #expect(navigation.coachesStack == stack + 1, "the landing made a new stack")
        #expect(!coachesStackBuilds(coach))
        #expect(coachesStackBuilds(session))
    }

    /// The same landing over a root that was on top keeps the stack and builds the page it pushed.
    @Test func aLandingWithAPageOverTheBareRootBuildsThatPage() {
        navigation.showCoaches(.mySessions, pushing: SessionDestination(bookingID: "b1", role: .coach))

        #expect(navigation.coachesStack == 0 && coachesStackBuilds(session) && !coachesStackBuilds(coach))
    }

    /// Once the path moves on from the landing, pages are built as before: whatever is pushed over the landed
    /// page, and, back on it, a page pushed again.
    @Test func aPushAfterTheLandingBuildsAsBefore() {
        let schedule = AnyHashable(CoachingDestination.schedule)
        navigation.showCoaches(.coaching, pushing: SessionDestination(bookingID: "b1", role: .coach))
        #expect(!coachesStackBuilds(schedule))

        navigation.pushOnCoaches(CoachingDestination.schedule)
        #expect(coachesStackBuilds(schedule) && coachesStackBuilds(coach), "the path holds pages, and no landing's alone")

        navigation.coachesPath.removeLast()
        #expect(navigation.coachesPath == NavigationPath([SessionDestination(bookingID: "b1", role: .coach)]))
        #expect(coachesStackBuilds(coach), "back on the landed page, a link's push is built")
    }

    /// A landing that leaves no page empties the path: the old top page is not built, as ever.
    @Test func aLandingOnTheBareRootBuildsNoPage() {
        navigation.pushOnCoaches(CoachDestination(id: "coach-1"))

        navigation.showCoaches(.mySessions)

        #expect(!coachesStackBuilds(coach) && !coachesStackBuilds(session))
    }

    /// The ways the path a landing left is emptied.
    enum Emptying: CaseIterable {
        case aPopToTheRoot, aLandingOnTheBareRoot, theSessionsEnd
    }

    /// The landing's page is forgotten with the path it stood on: popped, landed over, or gone with the session.
    @Test(arguments: Emptying.allCases)
    func theLandedPageIsForgottenOnceThePathIsEmptied(by emptying: Emptying) {
        navigation.showCoaches(.coaching, pushing: SessionDestination(bookingID: "b1", role: .coach))
        #expect(navigation.coachesPagePath.landing == session)

        switch emptying {
        case .aPopToTheRoot: navigation.popCoachesToRoot()
        case .aLandingOnTheBareRoot: navigation.showCoaches(.find)
        case .theSessionsEnd: navigation.sessionDidEnd()
        }
        #expect(navigation.coachesPagePath.landing == nil && !navigation.coachesPagePath.holdsPages)

        navigation.selectedTab = .coaches
        navigation.pushOnCoaches(CoachDestination(id: "coach-1"))
        #expect(coachesStackBuilds(coach), "the next page pushed is built")
    }
}
