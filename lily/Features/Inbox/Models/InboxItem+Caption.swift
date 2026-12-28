import Foundation

nonisolated extension InboxItem {
    /// One line for the Chats row: "Noor invited you to Climbing Buddies", "Event reminder · Sunset 5-a-side",
    /// "Match reminder · Tuesday Table Tennis", "Piotr asks for Lesson", "Marta proposes a new time for Lesson",
    /// "Marta confirms the Lesson pack" (a pack's notice that names no person or no offer reads as its
    /// caption, "Pack confirmed"); `nil` for a kind this build cannot draw.
    var caption: String? {
        switch kind {
        case .groupInvite:
            invite.map { AppBranding.Inbox.invitedYou(inviter: $0.inviterName, group: $0.groupName) }
        case .eventReminder:
            reminder.map { AppBranding.Groups.caption([AppBranding.Inbox.reminderTitle, $0.title]) }
        case .tournamentInvite:
            tournamentInvite.map { AppBranding.Inbox.invitedYou(inviter: $0.inviterName, group: $0.tournamentName) }
        case .matchReminder:
            matchReminder.map { AppBranding.Groups.caption([AppBranding.Inbox.matchReminderTitle, $0.tournamentName]) }
        case .eventInvite:
            eventInvite.map { AppBranding.Inbox.invitedYou(inviter: $0.inviterName, group: $0.title) }
        case .eventCancelled:
            eventCancelled.map { AppBranding.Inbox.wasCancelled($0.title) }
        case .groupOwnershipTransferred:
            groupOwnershipTransferred.map { AppBranding.Inbox.isNowYours($0.groupName) }
        case .bookingRequested, .bookingApproved, .bookingDeclined, .bookingCancelled, .bookingReminder,
             .bookingTimeProposed, .bookingTimeAccepted, .bookingTimeDeclined, .bookingNotes,
             .bookingExpired, .bookingTimeWithdrawn, .bookingWithdrawn:
            booking.flatMap { $0.sentence(for: kind) }
        case .packRequested, .packApproved, .packDeclined, .packClosed, .packCancelled:
            pack.flatMap { $0.sentence(for: kind) ?? PackNoticePayload.title(for: kind) }
        case .unknown:
            nil
        }
    }
}

/// When something starts, for a reminder card: the day as the chat's day chips name it, the clock time in the short
/// style, then how far off it is ("Today, 6:30 PM · in 1 hour"), so the reader has the time and the countdown in one
/// line. Day and countdown are judged against `now`, never the wall clock, and the clock time follows the calendar's
/// zone. The words are the app's language's (`AppLocale.locale`), never the calendar's own locale: the system's
/// calendar speaks the phone's language, which is not the one the reader chose in Settings.
nonisolated enum InboxTimeCaption {
    static func text(for date: Date, now: Date, calendar: Calendar) -> String {
        let locale = AppLocale.locale
        let timeStyle = Date.FormatStyle(date: .omitted,
                                         time: .shortened,
                                         locale: locale,
                                         calendar: calendar,
                                         timeZone: calendar.timeZone)
        let day = ChatDayLabel.text(for: date, now: now, calendar: calendar)
        let dayAndTime = AppBranding.Inbox.dayAndTime(day: day, time: date.formatted(timeStyle))
        // The event is the anchor and `now` the input: that way round reads "in 1 hour" for a game an hour ahead.
        let distance = now.formatted(Date.AnchoredRelativeFormatStyle(anchor: date,
                                                                      presentation: .named,
                                                                      unitsStyle: .wide,
                                                                      locale: locale,
                                                                      calendar: calendar))
        return AppBranding.Groups.caption([dayAndTime, distance])
    }
}

nonisolated extension ReminderPayload {
    func startsAtCaption(now: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        InboxTimeCaption.text(for: startsAt, now: now, calendar: calendar)
    }
}

nonisolated extension MatchReminderPayload {
    func startsAtCaption(now: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        InboxTimeCaption.text(for: scheduledAt, now: now, calendar: calendar)
    }
}

nonisolated extension EventCancelledPayload {
    func startsAtCaption(now: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        InboxTimeCaption.text(for: startsAt, now: now, calendar: calendar)
    }
}

nonisolated extension EventInvitePayload {
    func startsAtCaption(now: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        InboxTimeCaption.text(for: startsAt, now: now, calendar: calendar)
    }

    /// The event invite card's detail line: "Tennis · Today, 6:30 PM · in 1 hour".
    func details(now: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        AppBranding.Groups.caption([type.displayName, startsAtCaption(now: now, calendar: calendar)])
    }
}
