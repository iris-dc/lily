import Foundation

nonisolated extension CoachDraft {
    /// The coach this draft would make, as a player finds it right after the save: under the name typed, with
    /// nobody's review and no session yet, and with the next free start its general hours give by the backend's
    /// slot rule (`SlotCalendar`). The flow's last page draws the real card, prices and place from it, the place
    /// with the venue or without one. `nil` while the draft has no spot: a coach is found from somewhere.
    func preview(at now: Date) -> Coach? {
        guard let coordinate = area.coordinate else { return nil }
        let blank = Coach(id: AppConfig.Coaches.draftPreviewID,
                          displayName: trimmedDisplayName,
                          headline: "",
                          types: [],
                          coordinate: coordinate,
                          timeZone: timeZone,
                          offers: [],
                          createdAt: now)
        let coach = blank.saving(self, at: coordinate)
        let calendar = SlotCalendar(zone: coach.zone, weeklyHours: weeklyHours, overrides: [:])
        let nextFree = coach.listed ? coach.shortestOffer.flatMap { calendar.nextFree(minutes: $0.minutes, now: now) } : nil
        return coach.read(nextFreeAt: nextFree, includingHours: true)
    }
}
