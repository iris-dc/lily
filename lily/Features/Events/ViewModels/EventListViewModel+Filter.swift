import Foundation

/// The filter as the panel drives it, the list/map switch, and the interactions both report. Apart from the loading
/// logic so each file stays readable; every stored property lives in the main type.
extension EventListViewModel {
    /// Events were loaded but the filter hides all of them, so the screen offers to clear it instead of saying "nothing yet".
    var isEverythingFilteredOut: Bool { !events.isEmpty && visibleEvents.isEmpty }

    /// The content is not the answer for the user's position: the snapshot before any answer, or an answer loaded for
    /// no position or another one, while the position is known. The backend's answer for the position may hold other
    /// events entirely, so a filter that hides all of this is no verdict yet; a failed load ends the wait.
    var awaitsAnswerForPosition: Bool {
        requestPosition != nil && !loadFailed && (!hasLoaded || positionReason != nil)
    }

    func toggleType(_ type: EventType) {
        updateFilter { $0.toggle(type) }
    }

    func toggleTime(_ time: TimeOfDay) {
        updateFilter { $0.toggle(time) }
    }

    /// Back to the defaults (which still limit distance).
    func clearFilter() {
        updateFilter { $0.clear() }
    }

    /// Back to the defaults from the section on the screen rather than the panel, so it reports itself. With no
    /// filter on there is nothing to reset or report: the section takes a second tap while it fades.
    func resetFilter() {
        guard filter.isActive else { return }
        clearFilter()
        recordFilterApplied()
    }

    /// The criteria in words while the filter narrows anything: what the screen says beside the button's count.
    var filterLine: String? {
        filter.isActive ? EventFilterLine(filter).text : nil
    }

    /// The tournaments Explore shows beside the games, on the screen and on the map: the filter's sports and
    /// radius narrow them too.
    func narrowed(_ tournaments: [Tournament]) -> [Tournament] {
        tournaments.filter { filter.matches($0, from: userLocation) }
    }

    /// The groups in Explore's carousel, narrowed like the tournaments.
    func narrowed(_ groups: [SportGroup]) -> [SportGroup] {
        groups.filter { filter.matches($0, from: userLocation) }
    }

    /// Lifts every criterion, the default radius included: the way out when the defaults alone hide every event.
    /// Reached from the empty state rather than the panel, so it reports itself.
    func showEverything() {
        updateFilter { $0 = .everything }
        recordFilterApplied()
    }

    /// Distance from the user, formatted for the current locale, or `nil` while location is unknown.
    func distanceText(for event: SportEvent) -> String? {
        event.distance(from: userLocation)?.roadText()
    }

    /// Remembers what the panel opened on, so closing it reports one `filter_applied` only when something changed.
    func filterPanelOpened() {
        filterWhenPanelOpened = filter
    }

    func filterPanelClosed() {
        defer { filterWhenPanelOpened = nil }
        guard let opened = filterWhenPanelOpened, opened != filter else { return }
        recordFilterApplied()
    }

    func presentationChanged(to presentation: EventsPresentation) {
        recorder.record(.presentationChanged(presentation, at: now()))
    }

    private func recordFilterApplied() {
        recorder.record(.filterApplied(filter, at: now()))
    }
}
