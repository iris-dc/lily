import CoreGraphics

/// How a `PullUpPanel` reads a drag: what a finished one asks for, and how far the panel follows the finger
/// meanwhile. Travel is the finger's vertical travel, down positive.
nonisolated enum PullUpPanelDrag {
    enum Outcome: Equatable {
        case expand, fold, dismiss, stay
    }

    /// Up pulls a resting panel up; down folds a pulled-up one and sends a resting one away.
    static func outcome(travel: CGFloat, isExpanded: Bool) -> Outcome {
        let threshold = DesignTokens.Layout.mapPanelDragThreshold
        if travel <= -threshold { return isExpanded ? .stay : .expand }
        if travel >= threshold { return isExpanded ? .fold : .dismiss }
        return .stay
    }

    /// Where a drag is headed when the finger lifts: a flick counts for where it was going, not only where it got.
    static func settledTravel(travel: CGFloat, predicted: CGFloat) -> CGFloat {
        abs(predicted) > abs(travel) ? predicted : travel
    }

    /// A resting panel goes down with the finger, since that drag takes it away; any other drag only leans on it.
    static func offset(travel: CGFloat, isExpanded: Bool) -> CGFloat {
        if travel > 0, !isExpanded { return travel }
        return travel * DesignTokens.Layout.mapPanelDragResistance
    }
}
