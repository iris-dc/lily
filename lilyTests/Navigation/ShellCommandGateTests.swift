import Testing
@testable import lily

/// A menu command acts on the shell only while the tabs are what the user sees.
struct ShellCommandGateTests {
    private func gate(showsShell: Bool = true,
                      isLeavingShell: Bool = false,
                      isUnderAPage: Bool = false,
                      holdsShellSheet: Bool = false,
                      isPresenting: Bool = false) -> ShellCommandGate {
        ShellCommandGate(showsShell: showsShell,
                         isLeavingShell: isLeavingShell,
                         isUnderAPage: isUnderAPage,
                         holdsShellSheet: holdsShellSheet,
                         isPresenting: isPresenting)
    }

    @Test func aCommandActsOnTheBareShell() {
        #expect(gate().allows)
    }

    /// The profile sheet the shell asked for, and whatever another screen presented: Home's or a group's wizard,
    /// a review or request sheet, an invite link's sheet, an alert.
    @Test func aCreateShortcutIsRefusedUnderTheProfileSheetAndUnderAWizard() {
        #expect(!gate(holdsShellSheet: true).allows, "the profile sheet or the offer's cover")
        #expect(!gate(isPresenting: true).allows, "a wizard, a sheet or an alert of any screen")
    }

    @Test func aCommandIsRefusedOffTheShellAndUnderAPageOverIt() {
        #expect(!gate(showsShell: false).allows, "the landing")
        #expect(!gate(isLeavingShell: true).allows, "a shell on its way out")
        #expect(!gate(isUnderAPage: true).allows, "the interests page, the welcome offer")
    }
}
