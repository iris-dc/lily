import Foundation

/// One date's hours, written through the own-coach store. The coach itself holds no per-date hours, so nothing
/// of them is kept or read here: the slots behind the date changed, which the siblings learn from the change
/// counter.
extension MyCoachStore {
    /// How a write of a date's hours names itself in the log, and what that date reads once it landed.
    private struct HoursWrite {
        let what: String
        let done: String
        let landed: (ScheduleDay) -> Bool
    }

    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async -> Bool {
        let wanted = hours.merged
        let write = HoursWrite(what: "Setting the hours of \(day.wireText)",
                               done: "Hours of \(day.wireText) set (\(wanted.count) intervals)",
                               landed: { $0.overridden && $0.hours.merged == wanted })
        return await writeHours(write, on: day) { [repository] in try await repository.setHours(hours, on: day) }
    }

    func resetHours(on day: CalendarDay) async -> Bool {
        let write = HoursWrite(what: "Resetting the hours of \(day.wireText)",
                               done: "Hours of \(day.wireText) reset to the general ones",
                               landed: { !$0.overridden })
        return await writeHours(write, on: day) { [repository] in try await repository.resetHours(on: day) }
    }

    /// One write of a date's hours: a lost answer is read off that date's schedule.
    private func writeHours(_ write: HoursWrite, on day: CalendarDay, _ send: () async throws -> Void) async -> Bool {
        guard identity.currentUserID != nil else { return false }
        let readBack = LostAnswer<CoachSchedule>(category: .coaches,
                                                 logger: logger,
                                                 leavesOutcomeUnknown: { $0 == .network || $0 == .availabilityUpdateFailed },
                                                 refetch: { [repository] in try await repository.schedule(from: day, days: 1) },
                                                 apply: { _ in })
        let gate = writeGate()
        let landed = await gate.run(write.what,
                                    settling: { error in
                                        let settlement = await readBack.settle(write.what, despite: error) { fresh in
                                            fresh.day(day).map(write.landed)
                                        }
                                        return settlement.isLanded
                                    },
                                    send)
        guard landed else { return false }
        changes.recordChange()
        logger.info(.coaches, write.done)
        return true
    }
}
