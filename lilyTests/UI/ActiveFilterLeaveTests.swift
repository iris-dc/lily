import Testing
@testable import lily

/// Reset's moment on the section that says a filter is on (`ActiveFilterLeave`): the section leaves first and the
/// filter is lifted when it has gone, unless the reset was called off meanwhile.
struct ActiveFilterLeaveTests {
    @Test func aTapStartsTheLeaveAndItsEndLiftsTheFilter() {
        var leave = ActiveFilterLeave()
        #expect(!leave.isLeaving, "the section stands until Reset is tapped")
        let asked = leave.ask()
        #expect(asked)
        #expect(leave.isLeaving, "it draws nothing and keeps its place's taps while it goes")
        #expect(leave.lifts)
    }

    @Test func aSecondTapMeanwhileAsksForNothingMore() {
        var leave = ActiveFilterLeave()
        _ = leave.ask()
        let onItsWay = leave
        let askedAgain = leave.ask()
        #expect(!askedAgain)
        #expect(leave == onItsWay)
    }

    /// The filter's form came up, or the criteria were named anew, before the section had gone: it is back and
    /// its fade's end lifts nothing. A later tap is a reset of its own.
    @Test func aResetCalledOffBringsTheSectionBackAndLiftsNothing() {
        var leave = ActiveFilterLeave()
        _ = leave.ask()
        leave.callOff()
        #expect(!leave.isLeaving)
        #expect(!leave.lifts)

        let askedAgain = leave.ask()
        #expect(askedAgain, "the section stands again, so Reset can be asked again")
        #expect(leave.isLeaving && leave.lifts)
    }

    /// A section that stands has no reset on its way: a form opened over it changes nothing, and a section that
    /// left the screen during its fade, never called off, still lifts the filter its tap asked for.
    @Test func thereIsNothingToCallOffWhileTheSectionStands() {
        var leave = ActiveFilterLeave()
        leave.callOff()
        #expect(leave == ActiveFilterLeave())
        #expect(leave.lifts)
    }
}
