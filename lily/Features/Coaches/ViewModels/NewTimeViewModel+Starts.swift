import Foundation

/// The reads of the starts: the week on screen, whose failure is told, and the weeks off screen the page leans
/// on, read quietly. What to ask for is `KeptWeeks`' to say: the week on screen brings the next along where one
/// request holds both, and a week whose answer is still good is not asked for again. The reads are the page's
/// own, one at a time (`StartsFlight`), not its view's task's: a move asks for what the page then needs and
/// cancels nothing, so a week whose read is out is waited for, never asked for again, and the page that is
/// left ends what is out.
extension NewTimeViewModel {
    /// What a kept answer is stamped with and held against: the count of the changes to coaches and of the
    /// app's returns from the background. Both only ever go up, so their sum moves when either does, and a
    /// week read before the app was last away is stale like one read before a change: a start somebody else
    /// took meanwhile, or one whose time came, reached the page by no notice.
    var startsVersion: Int { changes.version + stay() }

    /// The time of a start the page drew as free, or holds as the choice, came: what the page keeps is older
    /// than the clock, so nothing is chosen or proposed, and the weeks are read again. The fresh answer holds
    /// no start that is not ahead as free, so the cell turns taken and a choice of it goes.
    func readAfterAStartsTimeCame() {
        logger.info(.coaches, "A start for a new time of booking \(booking.id) is not ahead any more; reading again")
        Task { [weak self] in await self?.reload() }
    }

    /// Reads the starts on screen unless the page holds an answer that is still good.
    func readShownWeek() async {
        await reads.run(ask: { [self] in shownAsk }, read: { [self] in await readShown($0) })
    }

    /// Reads the week that holds the choice, so a start chosen a page away is judged by what can be asked for now.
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

    /// The page opened a page in: once the week on screen is read, the week before the one it opened on is
    /// read too, so the way back does not slide in empty. Once, as the page opens: any other week behind is
    /// read when it is shown.
    func readWeekBeforeOpening() async {
        guard let before = weekBeforeOpening, !Task.isCancelled, kept.isFresh(week, at: startsVersion) else { return }
        weekBeforeOpening = nil
        await reads.run(ask: { [self] in aheadAsk(of: before) }, read: { [self] in await readOffScreen($0) })
    }

    /// What the week on screen needs read: nothing while its answer is good, and nothing on a page that is left.
    private var shownAsk: StartsAsk? {
        guard !hasLeft else { return nil }
        let version = startsVersion
        let read = kept.read(showing: week, next: nextWeek, at: version, in: booking.zone)
        return read.map { StartsAsk(read: $0, version: version) }
    }

    /// What a week off screen needs read, as the page stands once the read's turn comes: nothing while the
    /// week on screen is not read, and nothing while this one's answer is good.
    private func aheadAsk(of ahead: WeekSpan?) -> StartsAsk? {
        guard !hasLeft else { return nil }
        let version = startsVersion
        let read = kept.readAhead(of: ahead, showing: week, at: version, in: booking.zone)
        return read.map { StartsAsk(read: $0, version: version) }
    }

    /// One read of the starts on screen. A booking that is gone is reported and the page is left; any other
    /// failure is reported and offers a retry where the week has nothing to show. A failure of a read the
    /// page no longer asks for (it moved to another week, or a change made the read an old one) is told to
    /// nobody: the read the page asks for now speaks for it.
    private func readShown(_ ask: StartsAsk) async {
        do {
            try await fetch(ask.read)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            guard shownAsk == ask else {
                logUntold(error, reading: ask.read)
                return
            }
            logger.error(.coaches, "Loading the starts for a new time of booking \(booking.id), "
                + "week of \(ask.read.week.first.wireText) failed: \(error)")
            errorCenter.report(error)
            if AppError.wrapping(error) == .bookingNotFound {
                leave(with: nil)
            } else {
                kept.fail(ask.read)
            }
        }
    }

    /// One read of a week off screen: nobody waits for it, so a failure is logged and told to nobody, and the
    /// week is asked for again once it is on screen.
    private func readOffScreen(_ ask: StartsAsk) async {
        do {
            try await fetch(ask.read)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logUntold(error, reading: ask.read)
        }
    }

    /// A failure nobody is told of: a fault is logged as one, a booking that is gone, which the next read on
    /// screen will meet, as a warning.
    private func logUntold(_ error: any Error, reading read: StartsRead) {
        let level: LogLevel = AppError.wrapping(error) == .bookingNotFound ? .warning : .error
        logger.log(level, .coaches, "Reading ahead the starts for a new time of booking \(booking.id), "
            + "week of \(read.week.first.wireText) failed: \(error)")
    }

    /// Asks for the read's dates and keeps the answer for each of its weeks, at the version it was asked at; a
    /// choice the answer no longer offers goes with it.
    private func fetch(_ read: StartsRead) async throws {
        let version = startsVersion
        let slots = try await bookings.moveSlots(bookingID: booking.id, from: read.from, days: read.days)
        let horizon = now().addingTimeInterval(AppConfig.Coaches.bookingHorizon)
        kept.keep(newTimes(in: slots), of: read, at: version, horizon: horizon)
        logger.info(.coaches, "Loaded \(slots.slots.count) starts for a new time of booking \(booking.id), "
            + "week of \(read.week.first.wireText)" + (read.following == nil ? "" : " and the week after"))
        dropChoiceIfGone()
    }
}
