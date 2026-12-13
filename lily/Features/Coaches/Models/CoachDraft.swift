import Foundation

/// What a coach may set about themselves, as the become-a-coach wizard and the profile, offers and hours editors fill
/// it; `PUT /api/me/coach` takes all of it at once, but for the name the coach is listed under, which is the
/// account's display name and is saved through the profile. `issues` mirrors the backend's limits
/// (`AppConfig.Coaches`), so a draft that passes never earns a 400; `nameIssues` judges the name by the profile's
/// own limits. The place is kept as every create draft keeps one (`PlacePickingDraft`): a typed name counts only
/// once it was chosen, from a suggestion or on the map.
nonisolated struct CoachDraft: Hashable, Sendable, PlacePickingDraft {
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
        case placeNameMissing
        case placeNameTooLong
        case coordinateMissing
        /// A typed name beside a spot the user never chose: no tapped suggestion still naming the field and no
        /// spot set on the map.
        case placeNotChosen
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
    var locationName = ""
    /// The optional line under the address (the court, the entrance), appended to the stored name on the wire.
    var locationDetail = ""
    var coordinate: Coordinate?
    /// Whether the user chose `coordinate` on the map (or edits a stored coach); never on the wire.
    var spotPickedOnMap = false
    /// The name whose suggestion produced `coordinate`; never on the wire.
    var suggestedName: String?
    /// Where exactly the coach meets people at the place ("Clubhouse door, court 3"), as typed; blank is none.
    var meetingPoint = ""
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
        // A stored name that carries a detail suffix stays the address whole; the detail line starts empty.
        locationName = coach.locationName
        coordinate = coach.coordinate
        // The stored spot is the coach's choice: an edited name alone must not move them on the map.
        spotPickedOnMap = true
        meetingPoint = coach.meetingPoint ?? ""
        timeZone = coach.timeZone
        offers = coach.offers
        weeklyHours = coach.weeklyHours ?? []
        listed = coach.listed
    }

    var trimmedDisplayName: String { displayName.trimmed }
    var trimmedHeadline: String { headline.trimmed }
    /// The typed address alone; the wire carries `composedLocationName`.
    var trimmedLocationName: String { locationName.trimmed }
    /// The meeting point as it is stored; `nil` for a blank one, which the wire leaves out.
    var trimmedMeetingPoint: String? { meetingPoint.nonBlankTrimmed }
    /// The offers with their names as they are stored, each with the packs it lists.
    var trimmedOffers: [CoachOffer] {
        offers.map { CoachOffer(id: $0.id, name: $0.name.trimmed, minutes: $0.minutes, price: $0.price, packs: $0.packs) }
    }

    /// Every rule of the coach's route the draft breaks, in the order the wizard's pages ask: sports, about, offers,
    /// place with its meeting point, hours. The name is not this route's: `nameIssues`.
    var issues: [Issue] {
        typeIssues + textIssues + offerIssues + placeIssues + meetingPointIssues + hoursIssues
    }

    /// What the meeting point breaks: its length, counted as the backend counts it. Apart from the place's own
    /// issues, since its line stands under its own field.
    var meetingPointIssues: [Issue] {
        meetingPoint.trimmed.codePointCount > AppConfig.Coaches.meetingPointLimit ? [.meetingPointTooLong] : []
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

    /// Whether what `payload` would send equals what `coach` holds: how a save whose answer was lost is recognised
    /// as landed.
    func matches(_ coach: Coach) -> Bool {
        guard let coordinate else { return false }
        return coach.headline == trimmedHeadline && coach.about == about.trimmed && coach.types == types
            && coach.locationName == composedLocationName && coach.coordinate == coordinate && coach.timeZone == timeZone
            && coach.meetingPoint == trimmedMeetingPoint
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

    /// What the place itself breaks: its name and its spot.
    var placeIssues: [Issue] {
        var found: [Issue] = []
        if trimmedLocationName.isEmpty { found.append(.placeNameMissing) }
        if composedLocationName.wireLength > AppConfig.Coaches.locationNameMaxLength { found.append(.placeNameTooLong) }
        if coordinate == nil {
            found.append(.coordinateMissing)
        } else if !trimmedLocationName.isEmpty, !placeChosen {
            found.append(.placeNotChosen)
        }
        return found
    }

    private var hoursIssues: [Issue] {
        var found: [Issue] = []
        if weeklyHours.contains(where: { !$0.isValid }) { found.append(.hoursInvalid) }
        if weeklyHours.count > AppConfig.Coaches.maxWeeklyRules { found.append(.tooManyHoursRules) }
        return found
    }
}
