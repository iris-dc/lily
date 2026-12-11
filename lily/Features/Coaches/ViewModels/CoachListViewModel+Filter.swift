import Foundation

/// The filter as the sheet drives it, the search, and what Find shows for them. Apart from the loading logic so
/// each file stays readable; every stored property lives in the main type.
extension CoachListViewModel {
    /// What the screen lists: the coaches that pass the filter and answer the search, in the backend's order.
    /// Distance is judged from the user's position; while that is unknown the criterion is skipped.
    var visibleCoaches: [Coach] {
        coaches.filter { filter.matches($0, from: userLocation) && Self.answers($0, query: query) }
    }

    /// Nothing to show yet: no snapshot and no answer, from the first frame through the location wait and the
    /// first load. A snapshot, empty or not, is an answer the screen can show meanwhile.
    var isInitialLoad: Bool { !startedFromSnapshot && !freshness.hasLoaded && !loadFailed }

    /// True from a failed load until the next successful one.
    var loadFailed: Bool { freshness.loadFailed }

    /// The held coaches were asked for another sport than the filter names now, and the answer for this one is
    /// still out: what the device can filter out of them is no verdict yet. A failed load ends the wait.
    var awaitsAnswerForSport: Bool {
        !loadFailed && !isInitialLoad && contentSport != filter.sport
    }

    var state: CoachFindState {
        .resolve(isWaiting: isInitialLoad || awaitsAnswerForSport,
                 loadFailed: loadFailed,
                 hasCoaches: !coaches.isEmpty && contentSport == filter.sport,
                 hasVisibleCoaches: !visibleCoaches.isEmpty,
                 isNarrowed: filter.isActive || !query.trimmed.isEmpty)
    }

    /// What the price slider spans, cut to the coaches on the list in the user's currency and the cap in force;
    /// `nil` when no coach on the list is priced in that currency and no cap is set.
    var priceScale: CoachPriceScale? {
        CoachPriceScale(coaches: coaches, currencyCode: currencyCode(), cap: filter.maxPrice)
    }

    /// The currency the price row names when the list holds no price in it.
    var priceCurrencyCode: String { currencyCode() }

    func clearFilter() {
        updateFilter { $0.clear() }
    }

    /// The criteria in words while the filter narrows anything: what Find says beside the button's count.
    var filterLine: String? {
        filter.isActive ? CoachFilterLine(filter).text : nil
    }

    /// The way out when the search and the filter hide every coach: both are lifted.
    func showEverything() {
        query = ""
        clearFilter()
    }

    /// The sheet is about to show the filter: a cap kept from before the user changed their currency goes first.
    func filterPanelOpened() {
        if filter != filter.judged(in: currencyCode()) { updateFilter { _ in } }
    }

    /// The name, the headline and the sports' names, by the app's one search rule.
    private static func answers(_ coach: Coach, query: String) -> Bool {
        ([coach.displayName, coach.headline] + coach.types.map(\.displayName)).contains { $0.matchesSearch(query) }
    }
}
