import Testing
@testable import lily

/// Find's filter form against the pane the Coaches root shows (`FindFilterForm`): the form is Find's alone.
struct FindFilterFormTests {
    /// A notice's landing changes the pane under a form that is up: the form is dropped with the pane, so Find
    /// comes back without it.
    @Test(arguments: [CoachesSegment.mySessions, .coaching])
    func aPaneThatIsNotFindDropsTheForm(pane: CoachesSegment) {
        var form = FindFilterForm(isPresented: true)

        form.paneChanged(to: pane)
        #expect(!form.isPresented)

        form.paneChanged(to: .find)
        #expect(!form.isPresented, "nothing is left pending for Find's return")
    }

    @Test func aLandingOnFindLeavesTheFormUp() {
        var form = FindFilterForm(isPresented: true)

        form.paneChanged(to: .find)

        #expect(form.isPresented)
    }

    @Test(arguments: CoachesSegment.allCases)
    func noPaneRaisesAForm(pane: CoachesSegment) {
        var form = FindFilterForm()

        form.paneChanged(to: pane)

        #expect(!form.isPresented)
    }
}
