import Foundation

/// One rule of general availability as its editor fills it: the weekdays it holds on (ISO, Monday 1) and the hours,
/// both ends on the half-hour grid.
nonisolated struct HoursRuleDraft: Hashable, Sendable {
    enum Issue: CaseIterable, Hashable, Sendable {
        case daysMissing
        case endNotAfterStart
    }

    var days: Set<Int>
    var from: ClockTime
    var to: ClockTime

    /// A new rule: the one a coach is offered first, working days from morning to late afternoon.
    init(days: Set<Int> = Set(AppConfig.Coaches.firstRuleDays),
         from: ClockTime = AppConfig.Coaches.firstRuleHours.lowerBound,
         to: ClockTime = AppConfig.Coaches.firstRuleHours.upperBound) {
        self.days = days
        self.from = from
        self.to = to
    }

    init(rule: WeeklyHours) {
        self.init(days: Set(rule.days), from: rule.from, to: rule.to)
    }

    /// The starts a rule may begin at: every half hour of the day but its end.
    static var starts: [ClockTime] { times(from: .midnight, upTo: ClockTime.endOfDay.adding(minutes: -step)) }
    /// The ends a rule may close at, midnight included: every half hour after `from`.
    var ends: [ClockTime] { Self.times(from: from.adding(minutes: Self.step), upTo: .endOfDay) }

    var issues: [Issue] {
        var found: [Issue] = []
        if days.isEmpty { found.append(.daysMissing) }
        if to <= from { found.append(.endNotAfterStart) }
        return found
    }

    /// The rule as it is stored, its weekdays Monday first; `nil` while something is wrong with it.
    var rule: WeeklyHours? {
        let rule = WeeklyHours(days: days.sorted(), from: from, to: to)
        return issues.isEmpty && rule.isValid ? rule : nil
    }

    mutating func toggle(day: Int) {
        if days.contains(day) {
            days.remove(day)
        } else {
            days.insert(day)
        }
    }

    /// A start at or past the end moves the end along, an hour on, so the rule stays a stretch of time.
    mutating func setStart(_ time: ClockTime) {
        from = time
        if to <= from { to = from.adding(minutes: ClockTime.minutesPerHour) }
    }

    private static var step: Int { AppConfig.Coaches.slotStepMinutes }

    private static func times(from first: ClockTime, upTo last: ClockTime) -> [ClockTime] {
        stride(from: first.minutes, through: last.minutes, by: step).map(ClockTime.init(minutes:))
    }
}

nonisolated extension WeeklyHours {
    /// The first rule a new coach is offered, theirs to change or delete.
    static var firstOffered: WeeklyHours {
        WeeklyHours(days: AppConfig.Coaches.firstRuleDays,
                    from: AppConfig.Coaches.firstRuleHours.lowerBound,
                    to: AppConfig.Coaches.firstRuleHours.upperBound)
    }
}
