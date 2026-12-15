import SwiftUI
import Testing
@testable import lily

/// The pager of weeks: the page its scroll view stands on, and whose word that page is.
@MainActor
struct WeekPagerTests {
    @Test func thePageIsTheOneMostOfWhichIsInView() {
        #expect(WeekPaging.page(at: 0, pageWidth: 400, count: 10) == 0)
        #expect(WeekPaging.page(at: 199, pageWidth: 400, count: 10) == 0)
        #expect(WeekPaging.page(at: 201, pageWidth: 400, count: 10) == 1)
        #expect(WeekPaging.page(at: 1200, pageWidth: 400, count: 10) == 3)
        #expect(WeekPaging.page(at: -80, pageWidth: 400, count: 10) == 0, "a pull past the first page")
        #expect(WeekPaging.page(at: 3700, pageWidth: 400, count: 10) == 9, "and past the last")
        #expect(WeekPaging.page(at: 400, pageWidth: 0, count: 10) == nil, "before the pages have a width")
        #expect(WeekPaging.page(at: 0, pageWidth: 400, count: 0) == nil)
    }

    @Test func thePagesRestOnAPageOnlyWhereTheyStandOnOne() {
        #expect(WeekPaging.restsOnAPage(at: 800, pageWidth: 400))
        #expect(WeekPaging.restsOnAPage(at: 800.3, pageWidth: 400), "a fraction of a point is no gap")
        #expect(!WeekPaging.restsOnAPage(at: 930, pageWidth: 400))
        #expect(WeekPaging.restsOnAPage(at: 930, pageWidth: 0))
    }

    /// The user's drag: the model hears of a page the moment most of it is in view, and again where the pages
    /// come to rest; a week the drag brought is not sent back to the pager.
    @Test func theUsersDragTellsTheModelThePage() {
        let drive = WeekPagerDrive()
        let touched = drive.phaseChanged(to: .tracking, at: 0)
        let began = drive.phaseChanged(to: .interacting, at: 0)
        let crossed = drive.reported(1)
        #expect(touched == nil && began == nil && crossed == 1 && drive.page == 1)
        #expect(!drive.modelShows(1, sliding: true))

        let released = drive.phaseChanged(to: .decelerating, at: 1)
        let rested = drive.phaseChanged(to: .idle, at: 1)
        let still = drive.phaseChanged(to: .idle, at: 1)
        #expect(released == nil && rested == 1 && still == nil && drive.mover == .nobody)
    }

    /// The model's slide across two pages: the page between is reported and tells the model nothing, and
    /// neither does the rest. Nor does a window that changed width, after which the pages are moved back.
    @Test func theModelsOwnSlideTellsItNothing() {
        let drive = WeekPagerDrive()
        let first = drive.reported(0)
        #expect(first == nil && !drive.modelShows(nil, sliding: true) && !drive.modelShows(0, sliding: true))
        #expect(drive.modelShows(2, sliding: true))

        let began = drive.phaseChanged(to: .animating, at: 0)
        #expect(drive.mover == .model)
        let between = drive.reported(1)
        let arrived = drive.reported(2)
        let rested = drive.phaseChanged(to: .idle, at: 2)
        #expect(began == nil && between == nil && arrived == nil && rested == nil)
        #expect(drive.page == 2 && !drive.modelShows(2, sliding: true))

        let resized = drive.reported(5)
        #expect(resized == nil && drive.page == 5 && drive.modelShows(2, sliding: false))
    }

    /// The pages stand while nobody moves them and no slide of the model's is on its way: an arrow's slide
    /// counts from its tap, before the scroll view reports it, and a finger on the pages from its touch. A
    /// week shown at once moves nothing; a slide the scroll view said nothing of ends by its time.
    @Test func thePagesStandWhileNothingMovesThemOrIsAboutTo() {
        let drive = WeekPagerDrive()
        _ = drive.reported(0)
        #expect(drive.isAtRest && WeekPagesStand(drive: drive, count: 0).isAtRest)
        #expect(WeekPagesStand(drive: nil, count: 0).isAtRest, "outside a pager nothing moves")
        let asked = drive.modelShows(1, sliding: true)
        #expect(asked && !drive.isAtRest, "an arrow tapped, no slide reported yet")
        _ = drive.phaseChanged(to: .animating, at: 0)
        #expect(!drive.isAtRest && !drive.slideEnded(headingTo: 1), "the scroll view runs the slide: its phases end it")
        _ = drive.phaseChanged(to: .idle, at: 1)
        #expect(drive.isAtRest && !drive.slideEnded(headingTo: 1))

        _ = drive.phaseChanged(to: .tracking, at: 1)
        #expect(!drive.isAtRest, "a finger on the pages")
        _ = drive.phaseChanged(to: .idle, at: 1)
        let atOnce = drive.modelShows(2, sliding: false)
        #expect(atOnce && drive.isAtRest, "a week shown at once, under Reduce Motion")

        let nowhere = drive.modelShows(3, sliding: true)
        let ended = drive.slideEnded(headingTo: 3)
        #expect(nowhere && ended && drive.isAtRest && !drive.slideEnded(headingTo: 3))
        #expect(WeekPagesStand(drive: drive, count: 1) != WeekPagesStand(drive: drive, count: 2), "told when they come to stand")
    }

    /// The scroll view says the first slide is over, a second arrow sends the pages on, and only then the
    /// first slide's own end is told: it ends nothing of the second. The pages do not stand, and the slide the
    /// scroll view reports next is still the model's.
    @Test func aSlidesEndEndsItsOwnHeadingAlone() {
        let drive = WeekPagerDrive()
        _ = drive.reported(0)
        let first = drive.modelShows(1, sliding: true)
        _ = drive.phaseChanged(to: .animating, at: 0)
        _ = drive.phaseChanged(to: .idle, at: 1)
        let second = drive.modelShows(2, sliding: true)

        #expect(first && second && !drive.slideEnded(headingTo: 1), "the first slide's end, told late")
        #expect(!drive.isAtRest, "the pages are on their way to the third week")
        _ = drive.phaseChanged(to: .animating, at: 1)
        #expect(drive.mover == .model && drive.reported(2) == nil, "the model's slide tells the model nothing")
        #expect(!drive.slideEnded(headingTo: 2), "the scroll view runs the second slide: its phases end it")
        _ = drive.phaseChanged(to: .idle, at: 2)
        #expect(drive.isAtRest && !drive.slideEnded(headingTo: 2))
    }

    /// A touch that catches the model's slide makes the pages the user's: what they report from then on, and
    /// where they rest, goes to the model, and the week the drag brought is not sent back to the pager for
    /// the sake of a slide that is over.
    @Test func aTouchThatCatchesASlideMakesThePagesTheUsers() {
        let drive = WeekPagerDrive()
        let asked = drive.modelShows(2, sliding: true)
        let sliding = drive.phaseChanged(to: .animating, at: 0)
        let caught = drive.phaseChanged(to: .tracking, at: 0)
        let crossed = drive.reported(1)
        #expect(!drive.modelShows(1, sliding: true), "the model follows the drag, and the pages stay the finger's")
        let rested = drive.phaseChanged(to: .idle, at: 1)
        #expect(asked && sliding == nil && caught == nil && crossed == 1 && rested == 1)
    }

    /// A second arrow during a slide, the same way or back: a slide on its way is never sent elsewhere (the
    /// scroll view would draw its pages back to where the slide began). The week the model moved on to is
    /// kept while the slide runs, answered once where it comes to rest, and the pages are sent there from
    /// that page. A touch that catches the slide forgets it: where the pages rest then is the model's week.
    @Test func aWeekShownDuringASlideIsFollowedWhereTheSlideComesToRest() {
        let drive = WeekPagerDrive()
        _ = drive.reported(0)
        let first = drive.modelShows(1, sliding: true)
        let began = drive.phaseChanged(to: .animating, at: 0)
        #expect(first && began == nil && drive.mover == .model)
        #expect(!drive.modelShows(2, sliding: true), "the slide to the second week runs its course")
        #expect(drive.takeNext() == nil, "and the week is kept while it does")
        let rested = drive.phaseChanged(to: .idle, at: 1)
        let next = drive.takeNext()
        #expect(rested == nil && next == 2 && drive.takeNext() == nil, "answered once, where the slide rests")
        #expect(drive.modelShows(2, sliding: true) && !drive.isAtRest, "and sent on from the second week")

        _ = drive.phaseChanged(to: .animating, at: 1)
        let back = drive.modelShows(1, sliding: true)
        let again = drive.modelShows(2, sliding: true)
        _ = drive.phaseChanged(to: .idle, at: 2)
        #expect(!back && !again && drive.takeNext() == 2, "the newest week is the one kept")
        #expect(!drive.modelShows(2, sliding: true) && drive.isAtRest, "and the pages stand on it already")

        let asked = drive.modelShows(3, sliding: true)
        _ = drive.phaseChanged(to: .animating, at: 2)
        let kept = drive.modelShows(4, sliding: true)
        _ = drive.phaseChanged(to: .tracking, at: 2)
        let theUsers = drive.phaseChanged(to: .idle, at: 2)
        #expect(asked && !kept && theUsers == 2 && drive.takeNext() == nil, "a touch caught the slide")
    }

    /// A slide the model did not ask for (the system scrolling the pages for a VoiceOver user) is the user's:
    /// the model follows it. So is one that follows a move made at once, without a slide.
    @Test func aSlideTheModelDidNotAskForIsTheUsers() {
        let drive = WeekPagerDrive()
        let began = drive.phaseChanged(to: .animating, at: 0)
        let crossed = drive.reported(1)
        let rested = drive.phaseChanged(to: .idle, at: 1)
        #expect(began == nil && crossed == 1 && rested == 1)

        let asked = drive.modelShows(3, sliding: false)
        let later = drive.phaseChanged(to: .animating, at: 3)
        #expect(asked && later == nil && drive.mover == .user)

        let slid = drive.modelShows(4, sliding: true)
        _ = drive.phaseChanged(to: .animating, at: 3)
        _ = drive.phaseChanged(to: .idle, at: 4)
        let next = drive.phaseChanged(to: .animating, at: 4)
        #expect(slid && next == nil && drive.mover == .user, "a slide that came to rest is not awaited again")
    }
}
