import Foundation

/// The reads of the starts: the week on screen, whose failure is told, and the weeks off screen the page leans
/// on, read quietly. What to ask for is `KeptWeeks`' to say: the week on screen brings the next along where one
/// request holds both, and a week whose answer is still good is not asked for again. The reads are the page's
/// own, one at a time (`StartsFlight`), not its view's task's: a move asks for what the page then needs and
/// cancels nothing, so a week whose read is out is waited for, never asked for again, and the page that closes
/// ends what is out.
extension CoachScheduleViewModel {
    /// What one load is for: the view's task restarts when any part moves.
    struct LoadKey: Hashable {
        let offerID: String?
        let week: CalendarDay
        let version: Int
        /// How often the page stood again after a request that led nowhere.
        let returns: Int
    }

    /// What a kept answer is stamped with and held against: the count of the changes to coaches and of the
    /// app's returns from the background. Both only ever go up, so their sum moves when either does, and a
    /// week read before the app was last away is stale like one read before a change: a start somebody else
    /// took meanwhile, or one whose time came, reached the page by no notice.
    var startsVersion: Int { changes.version + stay() }

    /// A start the page drew as free, or holds as the choice, came too close to be asked for: what the page
    /// keeps is older than the clock, so nothing is chosen or asked for, and the weeks are read again; a
    /// choice the fresh answer no longer offers goes with it.
    func readAfterAStartsTimeCame() {
        logger.info(.coaches, "A start of coach \(coach.id) the page held as free came too close to ask for; reading again")
        Task { [weak self] in await self?.reload() }
    }

    /// Reads the starts on screen unless the page holds an answer that is still good.
    func readShownWeek() async {
        await reads.run(ask: { [self] in shownAsk }, read: { [self] in await readShown($0, recovering: true) })
    }

    /// Reads the week that holds the choice, so a start chosen a page away is judged by what the coach offers now.
    func readChosenWeek() async {
        await reads.run(ask: { [self] in aheadAsk(of: chosenWeek) }, read: { [self] in await readOffScreen($0) })
    }

    /// Reads the week the pages lead on to, so it is there before it slides in.
    func readNextWeek() async {
        await reads.run(ask: { [self] in aheadAsk(of: nextWeek) }, read: { [self] in await readOffScreen($0) })
    }

    /// The same read behind a caller that does not wait for it.
    func followWithNextWeek() {
        reads.follow(ask: { [self] in aheadAsk(of: nextWeek) }, read: { [self] in await readOffScreen($0) })
    }

    /// What the week on screen needs read: nothing while its answer is good, and nothing on a page that closed.
    private var shownAsk: StartsAsk? {
        guard !isClosed, let offer else { return nil }
        let version = startsVersion
        let read = keptWeeks(of: offer).read(showing: week, next: nextWeek, at: version, in: coach.zone)
        return read.map { StartsAsk(read: $0, offerID: offer.id, version: version) }
    }

    /// What a week off screen needs read, as the page stands once the read's turn comes: nothing while the
    /// week on screen is not read, and nothing while this one's answer is good.
    private func aheadAsk(of ahead: WeekSpan?) -> StartsAsk? {
        guard !isClosed, let offer else { return nil }
        let version = startsVersion
        let read = keptWeeks(of: offer).readAhead(of: ahead, showing: week, at: version, in: coach.zone)
        return read.map { StartsAsk(read: $0, offerID: offer.id, version: version) }
    }

    private func keptWeeks(of offer: CoachOffer) -> KeptWeeks {
        kept[offer.id] ?? KeptWeeks()
    }

    /// One read of the starts on screen. A refusal that says the coach on screen is not the coach the backend
    /// holds earns one read of the coach and, where the page then still asks for these starts, one more read
    /// of them; starts the coach as read asks for instead are the next read's. A failure of a read the page
    /// no longer asks for (it moved to another week or offer, or a change made the read an old one) is told
    /// to nobody: the read the page asks for now speaks for it.
    private func readShown(_ ask: StartsAsk, recovering: Bool) async {
        guard let offer, offer.id == ask.offerID else { return }
        do {
            try await fetch(ask.read, of: offer)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            guard shownAsk == ask else {
                logUntold(error, reading: ask.read, of: offer)
                return
            }
            if recovering, Self.saysTheCoachMoved(error) {
                logger.warning(.coaches, "Starts of coach \(coach.id), offer \(offer.id) refused (\(error)); "
                    + "reading the coach again")
                if await readCoach() {
                    if shownAsk == ask { await readShown(ask, recovering: false) }
                    return
                }
                guard !isClosed, !Task.isCancelled else { return }
            }
            logger.error(.coaches, "Loading starts of coach \(coach.id), offer \(offer.id), "
                + "week of \(ask.read.week.first.wireText) failed: \(error)")
            kept[offer.id, default: KeptWeeks()].fail(ask.read)
            errorCenter.report(error)
        }
    }

    /// One read of a week off screen: nobody waits for it, so a failure is logged and told to nobody, and the
    /// week is asked for again once it is on screen.
    private func readOffScreen(_ ask: StartsAsk) async {
        guard let offer, offer.id == ask.offerID else { return }
        do {
            try await fetch(ask.read, of: offer)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logUntold(error, reading: ask.read, of: offer)
        }
    }

    /// A failure nobody is told of: a fault is logged as one, a refusal the next read on screen will meet as
    /// a warning.
    private func logUntold(_ error: any Error, reading read: StartsRead, of offer: CoachOffer) {
        let level: LogLevel = Self.saysTheCoachMoved(error) ? .warning : .error
        logger.log(level, .coaches, "Reading ahead the starts of coach \(coach.id), offer \(offer.id), "
            + "week of \(read.week.first.wireText) failed: \(error)")
    }

    /// Asks for the read's dates and keeps the answer for each of its weeks, at the version it was asked at; a
    /// choice the answer no longer offers goes with it.
    private func fetch(_ read: StartsRead, of offer: CoachOffer) async throws {
        let version = startsVersion
        let slots = try await repository.slots(coachID: coach.id, offerID: offer.id, from: read.from, days: read.days)
        let horizon = now().addingTimeInterval(AppConfig.Coaches.bookingHorizon)
        kept[offer.id, default: KeptWeeks()].keep(slots.slots, of: read, at: version, horizon: horizon)
        logger.info(.coaches, "Loaded \(slots.slots.count) starts of coach \(coach.id), offer \(offer.id), "
            + "week of \(read.week.first.wireText)" + (read.following == nil ? "" : " and the week after"))
        dropChoiceIfGone()
    }

    private static func saysTheCoachMoved(_ error: any Error) -> Bool {
        let refusal = error as? AppError
        return refusal == .offerNotFound || refusal == .coachNotFound
    }
}
