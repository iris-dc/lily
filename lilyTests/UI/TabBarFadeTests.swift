import Testing
import UIKit
@testable import lily

@MainActor
struct TabBarFadeTests {
    /// A tab bar controller on screen with one anchor in each of its two tabs' views.
    @MainActor
    private struct Stage {
        let tabs = UITabBarController()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let anchors: [TabBarFadeAnchor]

        init() {
            let children = [UIViewController(), UIViewController()]
            tabs.viewControllers = children
            window.rootViewController = tabs
            window.isHidden = false
            anchors = children.map { child in
                let anchor = TabBarFadeAnchor()
                child.loadViewIfNeeded()
                child.view.addSubview(anchor)
                return anchor
            }
            tabs.view.layoutIfNeeded()
        }
    }

    @Test func theAnchorFadesTheBarOfTheControllerItsStackSitsIn() {
        let stage = Stage()
        defer { stage.window.isHidden = true }

        stage.anchors[0].setFaded(true)
        #expect(stage.tabs.tabBar.alpha == 0)
        stage.anchors[0].setFaded(false)
        #expect(stage.tabs.tabBar.alpha == 1)
    }

    /// The app has one bar: an opacity one tab left behind must not stand when another tab comes on screen.
    @Test func aTabComingOnScreenPutsTheBarWhereItsOwnStackHasIt() {
        let stage = Stage()
        defer { stage.window.isHidden = true }
        stage.anchors[0].setFaded(true)
        #expect(stage.tabs.tabBar.alpha == 0)

        stage.tabs.selectedIndex = 1
        stage.tabs.view.layoutIfNeeded()

        #expect(stage.anchors[1].window != nil, "the selected tab's view is on screen")
        #expect(stage.tabs.tabBar.alpha == 1, "the second tab's stack never faded the bar")
    }

    /// The bar is shared: a stack whose tab is not on screen changes nothing until its tab is.
    @Test func aTabThatIsNotOnScreenHasNoSay() {
        let stage = Stage()
        defer { stage.window.isHidden = true }
        #expect(stage.anchors[1].window == nil, "the second tab's view is not on screen")

        stage.anchors[1].setFaded(true)
        #expect(stage.tabs.tabBar.alpha == 1, "the bar stays as the tab on screen has it")

        stage.tabs.selectedIndex = 1
        stage.tabs.view.layoutIfNeeded()
        #expect(stage.tabs.tabBar.alpha == 0, "on screen, the stack's own wish stands")
    }

    @Test func anAnchorOutsideATabBarControllerDoesNothing() {
        let anchor = TabBarFadeAnchor()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.isHidden = false
        defer { window.isHidden = true }
        window.addSubview(anchor)
        anchor.setFaded(true)
        #expect(anchor.window === window)
    }
}
