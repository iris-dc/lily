import CoreGraphics
import Testing
@testable import lily

@MainActor
@Suite("FloatingButtonLift")
struct FloatingButtonLiftTests {
    private let rest = DesignTokens.Layout.floatingButtonBottomPadding
    private let gap = DesignTokens.Layout.floatingButtonPanelGap
    private let clearance = DesignTokens.Layout.floatingButtonTopClearance

    private func lift(reach: CGFloat, button: CGFloat = 56, container: CGFloat = 680) -> CGFloat? {
        FloatingButtonLift.lift(panelReach: reach, buttonHeight: button, containerHeight: container)
    }

    @Test("With no panel the button stays where it rests, whatever the room")
    func noPanel() {
        #expect(lift(reach: 0) == 0)
        #expect(lift(reach: 0, container: 0) == 0)
    }

    @Test("Over a panel the button's foot stands the gap above the panel's top edge")
    func overAPanel() {
        #expect(lift(reach: 340) == 340 + gap - rest)
        #expect(rest + (lift(reach: 340) ?? 0) == 340 + gap, "foot at the panel's reach plus the gap")
    }

    @Test("A panel that stays under the resting button never moves it down")
    func aPanelUnderTheRestingButton() {
        #expect(lift(reach: 1) == 0)
        #expect(lift(reach: max(rest - gap, 1)) == 0, "the gap above it is there already")
    }

    @Test("The button gives way where it would ride into what stands in the top corner")
    func noRoom() {
        let button: CGFloat = 56
        let container: CGFloat = 480
        let tallest = container - clearance - button - gap
        #expect(lift(reach: tallest, button: button, container: container) != nil, "just fits")
        #expect(lift(reach: tallest + 1, button: button, container: container) == nil)
    }

    private func move(from lift: CGFloat, to target: CGFloat?, isAway: Bool = false) -> FloatingButtonLift.Move {
        FloatingButtonLift.move(from: lift, to: target, isAway: isAway)
    }

    @Test("Up with the panel at once; down beside a panel that folds, and only after one that has gone has faded")
    func riseAndFall() {
        #expect(move(from: 0, to: 350) == .rise)
        #expect(move(from: 350, to: 420) == .rise, "a panel pulled up")
        #expect(move(from: 420, to: 350) == .fall(after: 0), "a panel folding takes the button down with it")
        #expect(move(from: 350, to: 0) == .fall(after: DesignTokens.Duration.mapPanelLeave))
    }

    @Test("With no room the button gives way; back in sight only once the panel is out of the way")
    func givingWayAndComingBack() {
        #expect(move(from: 350, to: nil) == .giveWay)
        #expect(move(from: 350, to: 350, isAway: true) == .comeBack(after: DesignTokens.Duration.normal))
        #expect(move(from: 350, to: 0, isAway: true) == .comeBack(after: DesignTokens.Duration.mapPanelLeave))
        #expect(move(from: 0, to: nil, isAway: true) == .giveWay, "still no room")
    }
}
