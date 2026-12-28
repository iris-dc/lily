/// Whether a settle of the location picker's map is the user's choice of a spot.
nonisolated enum PickerSettlePolicy {
    /// Only a settle of a camera the person set is a choice: the map's own arrival settles more than once, and
    /// before its frame has its final size the point under the pin can be far from where the map opened. A
    /// settle the person caused is judged by the move when there is a spot to measure against: at least
    /// `minimumMoveMeters` from it is a choice, anything closer a nudge below the map's precision.
    static func isAChoice(_ spot: Coordinate,
                          current: Coordinate?,
                          movedByUser: Bool,
                          minimumMoveMeters: Double = AppConfig.Location.pickerMinimumMoveMeters) -> Bool {
        guard movedByUser else { return false }
        guard let current else { return true }
        return current.distance(to: spot) >= minimumMoveMeters
    }

    /// The spot Done chooses over a draft whose place is not chosen yet: where the person's last move left the
    /// pin (`underPin`), or the proposal the map opened on while they moved nothing. A draft without a spot has
    /// nothing to confirm, since the map only arrived somewhere.
    static func spotConfirmedByDone(underPin: Coordinate?, proposal: Coordinate?) -> Coordinate? {
        guard let proposal else { return nil }
        return underPin ?? proposal
    }
}
