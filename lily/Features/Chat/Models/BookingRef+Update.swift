import Foundation

/// What the card of a `booking_update` row says and offers, read from the row alone.
nonisolated extension BookingRef {
    private typealias Copy = AppBranding.Coaches.BookingUpdate

    /// The card's caption, by what happened; `nil` for an update this build cannot name, which is a plain line.
    var updateTitle: String? { event?.title }

    /// The line under the caption, as the reader sees it. An approval, a decline and a new time accepted say the
    /// offer alone. A cancellation says who called the session off, a proposal who proposes and the notes who
    /// left them: "You cancelled Lesson" for whoever acted, "Marta cancels Lesson" for the other side. A proposed
    /// time that was declined or taken back says that the session keeps its time, to both. A request that
    /// reached its start unanswered is nobody's doing: its row stands in the name of the person who asked, who
    /// reads "Your request for Lesson was not answered in time", and the coach "Piotr's request for Lesson was
    /// not answered in time". A request taken back while it waited reads "You withdrew your request for
    /// Lesson" to the person who asked and "Piotr withdraws the request for Lesson" to the coach. `person` and
    /// `offer` may be stand-ins, so a card can set the two in bold wherever a language puts them.
    func updateSentence(isOwn: Bool, person: String, offer: String) -> String {
        switch event {
        case .cancelled:
            return isOwn ? Copy.youCancelled(offer: offer) : AppBranding.Coaches.Notice.cancelled(by: person, offer: offer)
        case .timeProposed:
            return isOwn ? Copy.youProposedTime(offer: offer) : Copy.timeProposed(by: person, offer: offer)
        case .timeDeclined, .timeWithdrawn:
            return Copy.keepsItsTime(offer: offer)
        case .notes:
            return isOwn ? Copy.youLeftNotes(offer: offer) : Copy.notesLeft(by: person, offer: offer)
        case .expired:
            return isOwn ? Copy.yourRequestExpired(offer: offer) : Copy.requestExpired(of: person, offer: offer)
        case .withdrawn:
            return isOwn ? Copy.youWithdrewRequest(offer: offer) : Copy.requestWithdrawn(by: person, offer: offer)
        case .approved, .declined, .timeAccepted, .unknown, nil:
            return offer
        }
    }

    /// The same line with the names in it; `sender` is whoever the row was posted as.
    func updateSentence(isOwn: Bool, sender: String) -> String {
        updateSentence(isOwn: isOwn, person: sender, offer: offerName)
    }

    /// A proposed time that came to nothing: the card says so in a lower voice than one that changes the session.
    var keepsTheSessionAsItWas: Bool { event == .timeDeclined || event == .timeWithdrawn }

    /// The time the card's clock line shows: the proposed one on a proposal that names it, the session's own on
    /// every other row (the new one where a new time was accepted, the one it keeps where one was not).
    var cardTime: DateInterval {
        if event == .timeProposed, let proposedTime { return proposedTime }
        return DateInterval(start: startsAt, end: max(startsAt, endsAt))
    }

    /// A proposal that names its time: its card sets the proposed time over the one it would replace.
    private var setsTwoTimes: Bool { event == .timeProposed && proposedStartsAt != nil }

    /// "Tomorrow, 18:00 – 19:00": the card's clock line, `cardTime` with its day as an agenda names it. Over
    /// the time it would replace a proposed time spells its date as that line does ("Sun 20 Dec, 13:00 –
    /// 14:00"), so the card's two lines name their days the same way.
    func timeLine(now: Date, format: SessionTimeFormat = SessionTimeFormat()) -> String {
        let time = cardTime
        return format.session(from: time.start, to: time.end, relativeTo: setsTwoTimes ? nil : now)
    }

    /// "Instead of Sat 19 Dec, 12:00 – 13:00": the time a proposed one would replace, on a proposal that names
    /// its time and on no other row. The date is spelled, never "Tomorrow": it stands inside a sentence.
    func replacedTimeLine(format: SessionTimeFormat = SessionTimeFormat()) -> String? {
        guard setsTwoTimes else { return nil }
        return AppBranding.Coaches.SessionProposals.insteadOf(format.session(from: startsAt, to: endsAt))
    }

    /// "Park Tennis Club · clubhouse door, court 3": where the session meets once its time is settled (an
    /// approval, a new time accepted), the place and then the coach's word on where exactly; `nil` on any other
    /// update and on a row that names neither.
    var placeLine: String? {
        guard event?.settlesTheSession == true else { return nil }
        let parts = [locationName, meetingPoint].compactMap(\.nonBlankTrimmed)
        return parts.isEmpty ? nil : AppBranding.Groups.caption(parts)
    }

    /// The place, while the way there and the calendar are of use: on a row that settles the session, until the
    /// session at the time the row names has ended.
    func wayThere(at now: Date) -> EventLocation? {
        guard event?.settlesTheSession == true, endsAt > now else { return nil }
        return place
    }

    /// The session as a calendar event: named by the offer and the other person, at its place, from its start to
    /// its end; `nil` without the place. The row names no zone, so the event is kept in `zone`, the device's;
    /// its instants are the session's whatever the zone.
    func calendarDraft(with counterpart: String?, in zone: TimeZone = .autoupdatingCurrent) -> CalendarDraft? {
        guard let place else { return nil }
        let title = counterpart.nonBlankTrimmed.map { AppBranding.Coaches.Notice.session(offer: offerName, with: $0) }
        return CalendarDraft(title: title ?? offerName,
                             locationName: place.name,
                             coordinate: place.coordinate,
                             start: startsAt,
                             end: endsAt,
                             timeZone: zone)
    }
}
