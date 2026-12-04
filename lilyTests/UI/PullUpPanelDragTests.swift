import CoreGraphics
import Testing
@testable import lily

@MainActor
@Suite("PullUpPanelDrag")
struct PullUpPanelDragTests {
    private let threshold = DesignTokens.Layout.mapPanelDragThreshold

    @Test("A drag up pulls a resting panel up and leaves a pulled-up one as it is")
    func up() {
        #expect(PullUpPanelDrag.outcome(travel: -threshold, isExpanded: false) == .expand)
        #expect(PullUpPanelDrag.outcome(travel: -threshold * 3, isExpanded: true) == .stay)
    }

    @Test("A drag down folds a pulled-up panel and sends a resting one away")
    func down() {
        #expect(PullUpPanelDrag.outcome(travel: threshold, isExpanded: true) == .fold)
        #expect(PullUpPanelDrag.outcome(travel: threshold, isExpanded: false) == .dismiss)
    }

    @Test("A drag short of the threshold changes nothing", arguments: [true, false])
    func short(isExpanded: Bool) {
        #expect(PullUpPanelDrag.outcome(travel: threshold - 1, isExpanded: isExpanded) == .stay)
        #expect(PullUpPanelDrag.outcome(travel: 1 - threshold, isExpanded: isExpanded) == .stay)
        #expect(PullUpPanelDrag.outcome(travel: 0, isExpanded: isExpanded) == .stay)
    }

    @Test("A flick counts for where it was headed, a slow drag for where it got")
    func flick() {
        #expect(PullUpPanelDrag.settledTravel(travel: -10, predicted: -180) == -180)
        #expect(PullUpPanelDrag.settledTravel(travel: 60, predicted: 62) == 62)
        #expect(PullUpPanelDrag.settledTravel(travel: 60, predicted: 20) == 60)
    }

    @Test("A resting panel goes down with the finger; every other drag only leans on it")
    func follows() {
        let resistance = DesignTokens.Layout.mapPanelDragResistance
        #expect(PullUpPanelDrag.offset(travel: 60, isExpanded: false) == 60)
        #expect(PullUpPanelDrag.offset(travel: -60, isExpanded: false) == -60 * resistance)
        #expect(PullUpPanelDrag.offset(travel: 60, isExpanded: true) == 60 * resistance)
        #expect(PullUpPanelDrag.offset(travel: -60, isExpanded: true) == -60 * resistance)
        #expect(PullUpPanelDrag.offset(travel: 0, isExpanded: false) == 0)
    }
}
