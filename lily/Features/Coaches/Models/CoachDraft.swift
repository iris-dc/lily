import Foundation

/// What a coach may set about themselves, as the become-a-coach wizard and the profile, offers and hours editors fill
/// it; `PUT /api/me/coach` takes all of it at once, but for the name the coach is listed under, which is the
/// account's display name and is saved through the profile. `issues` mirrors the backend's limits
/// (`AppConfig.Coaches`), so a draft that passes never earns a 400; `nameIssues` judges the name by the profile's
/// own limits. Where the coach works is an area, which every coach has and is found by: a spot picked as every
/// create draft's is (`CoachAreaDraft`). A venue is theirs to name or to leave out, a named one needs a spot
/// that was chosen as a venue's, and a meeting point goes only with a venue.
nonisolated struct CoachDraft: Hashable, Sendable {
    enum Issue: CaseIterable, Hashable, Sendable {
        case nameMissing
        /// The name every account starts under until its owner picks one: no name of one's own.
        case nameIsPlaceholder
        case nameTooLong
        case headlineMissing
        case headlineTooLong
        case aboutTooLong
        case typesMissing
        case tooManyTypes
        case offersMissing
        case tooManyOffers
        case offerNameMissing
        case offerNameTooLong
        case offerLengthInvalid
        /// The venue's name is longer than the backend takes.
        case placeNameTooLong
        /// No area: the draft has no spot at all.
        case coordinateMissing
        /// A spot the coach never chose: no tapped suggestion still standing for it and none set on the map.
        case placeNotChosen
        /// A venue is named over a spot that is an area's alone: a town's centre, or a spot stored without a
        /// venue, which the backend keeps coarse.
        case venueSpotNotSet
        case meetingPointTooLong
        case hoursInvalid
        case tooManyHoursRules
    }

    /// The name the coach is listed under: the account's display name, filled in by the editor and saved through
    /// the profile's rename; never on this route's wire.
    var displayName = ""
    var headline = ""
    var about = ""
    var types: [EventType] = []
    /// The area the coach works in, as the picker holds it; its spot alone is stored.
    var area = CoachAreaDraft()
    /// The venue's name as typed; blank is none, which the wire leaves out.
    var venueName = ""
    /// The venue's name as the stored coach has it, for an edit: a field that still reads so was not typed in
    /// this draft. Never on the wire.
    var storedVenueName: String?
    /// The name the last tapped venue gave the field: one that still reads so goes with the next suggestion.
    /// Never on the wire.
    var suggestedVenueName: String?
    /// Where exactly the coach meets people at the venue ("Clubhouse door, court 3"), as typed; blank is none,
    /// and without a venue it is not sent whatever it holds.
    var meetingPoint = ""
    /// The meeting point as the stored coach has it, for an edit: words that still read so describe the stored
    /// venue and were not typed in this draft. Never on the wire.
    var storedMeetingPoint: String?
    /// IANA id of the zone the hours are local to: the device's for a new coach, the stored one on an edit.
    var timeZone: String
    var offers: [CoachOffer] = []
    var weeklyHours: [WeeklyHours] = []
    /// Whether the coach shows in the list and can be booked; off is "paused".
    var listed = true

    /// A new coach's empty draft, in the device's zone.
    init(timeZone: TimeZone = .current) {
        self.timeZone = timeZone.identifier
    }

    /// The caller's own coach as it is stored, for an edit; `weeklyHours` comes only with `GET /api/me/coach`.
    init(coach: Coach) {
        headline = coach.headline
        about = coach.about
        types = coach.types
        area = CoachAreaDraft(stored: coach.coordinate, hasVenue: coach.venueName != nil)
        venueName = coach.venueName ?? ""
        storedVenueName = coach.venueName
        meetingPoint = coach.meetingPoint ?? ""
        storedMeetingPoint = coach.meetingPoint
        timeZone = coach.timeZone
        offers = coach.offers
        weeklyHours = coach.weeklyHours ?? []
        listed = coach.listed
    }

    var trimmedDisplayName: String { displayName.trimmed }
    var trimmedHeadline: String { headline.trimmed }
    /// The area's spot: where the coach is found from, and the venue's own spot when one is named.
    var coordinate: Coordinate? { area.coordinate }
    /// The venue's name as it is stored; `nil` for a blank one, which the wire leaves out.
    var trimmedVenueName: String? { venueName.nonBlankTrimmed }
    /// The meeting point as it is stored; `nil` for a blank one and for any without a venue, which the wire
    /// leaves out.
    var trimmedMeetingPoint: String? { trimmedVenueName == nil ? nil : meetingPoint.nonBlankTrimmed }
    /// The offers with their names as they are stored, each with the packs it lists.
    var trimmedOffers: [CoachOffer] {
        offers.map { CoachOffer(id: $0.id, name: $0.name.trimmed, minutes: $0.minutes, price: $0.price, packs: $0.packs) }
    }

    /// Every rule of the coach's route the draft breaks, in the order the wizard's pages ask: sports, about, offers,
    /// the area, the venue with its spot and its meeting point, hours. The name is not this route's: `nameIssues`.
    var issues: [Issue] {
        typeIssues + textIssues + offerIssues + areaIssues + venueSpotIssues + venueIssues + meetingPointIssues
            + hoursIssues
    }

    /// What the area breaks: there is no spot, or the one there is was only proposed.
    var areaIssues: [Issue] {
        if area.coordinate == nil { return [.coordinateMissing] }
        return area.isChosen ? [] : [.placeNotChosen]
    }

    /// What a named venue breaks about its spot: the area is chosen, but its spot was never chosen as a venue's,
    /// so the pin, the directions and the calendar would lead to the middle of an area. Its line stands under
    /// the map's row, which is where it is put right.
    var venueSpotIssues: [Issue] {
        trimmedVenueName != nil && area.isChosen && !area.pinsVenue ? [.venueSpotNotSet] : []
    }

    /// What the venue breaks: the length of its name. Apart from the area's issues, since its line stands under
    /// its own field.
    var venueIssues: [Issue] {
        venueName.trimmed.wireLength > AppConfig.Coaches.locationNameMaxLength ? [.placeNameTooLong] : []
    }

    /// What the meeting point breaks: its length, counted as the backend counts it, and only where it is sent,
    /// with a venue. Its line stands under its own field too.
    var meetingPointIssues: [Issue] {
        (trimmedMeetingPoint?.codePointCount ?? 0) > AppConfig.Coaches.meetingPointLimit ? [.meetingPointTooLong] : []
    }

    /// What the name breaks: the profile's own rule (`DisplayNameDraft`), and the backend's for a coach, who is
    /// never listed under the name every account starts with (`DISPLAY_NAME_REQUIRED`, judged of that name exactly).
    var nameIssues: [Issue] {
        if trimmedDisplayName == AppConfig.DisplayName.backendDefault { return [.nameIsPlaceholder] }
        return DisplayNameDraft(text: displayName).issues.map { issue in
            switch issue {
            case .nameMissing: .nameMissing
            case .nameTooLong: .nameTooLong
            }
        }
    }

    /// Whether `coach` holds what a save of this draft stores: how a save whose answer was lost is recognised as
    /// landed. The spot is judged by the rule of what a save keeps of it (`isStored(_:as:)`).
    func matches(_ coach: Coach) -> Bool {
        guard let coordinate = area.coordinate else { return false }
        return coach.headline == trimmedHeadline && coach.about == about.trimmed && coach.types == types
            && coach.venueName == trimmedVenueName && isStored(coordinate, as: coach.coordinate)
            && coach.timeZone == timeZone && coach.meetingPoint == trimmedMeetingPoint
            && coach.offers == trimmedOffers && coach.weeklyHours == weeklyHours && coach.listed == listed
    }

    private var typeIssues: [Issue] {
        if types.isEmpty { return [.typesMissing] }
        return types.count > AppConfig.Coaches.typesRange.upperBound ? [.tooManyTypes] : []
    }

    private var textIssues: [Issue] {
        var found: [Issue] = []
        if trimmedHeadline.isEmpty { found.append(.headlineMissing) }
        if trimmedHeadline.wireLength > AppConfig.Coaches.headlineLength.upperBound { found.append(.headlineTooLong) }
        if about.trimmed.wireLength > AppConfig.Coaches.aboutMaxLength { found.append(.aboutTooLong) }
        return found
    }

    private var offerIssues: [Issue] {
        if offers.isEmpty { return [.offersMissing] }
        var found: [Issue] = []
        if offers.count > AppConfig.Coaches.offersRange.upperBound { found.append(.tooManyOffers) }
        if offers.contains(where: { $0.name.trimmed.isEmpty }) { found.append(.offerNameMissing) }
        let longestName = AppConfig.Coaches.offerNameLength.upperBound
        if offers.contains(where: { $0.name.trimmed.wireLength > longestName }) { found.append(.offerNameTooLong) }
        if offers.contains(where: { !$0.hasValidLength }) { found.append(.offerLengthInvalid) }
        return found
    }

    private var hoursIssues: [Issue] {
        var found: [Issue] = []
        if weeklyHours.contains(where: { !$0.isValid }) { found.append(.hoursInvalid) }
        if weeklyHours.count > AppConfig.Coaches.maxWeeklyRules { found.append(.tooManyHoursRules) }
        return found
    }
}
