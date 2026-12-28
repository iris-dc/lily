import Foundation

/// The start and the results, from the detail. Every write answers the whole detail, which replaces the one on screen
/// and reaches the lists behind through `onChange`; a match write whose answer was lost, or that a stale detail
/// earned a refusal, is read back before it is reported. Who may do what is `TournamentPermissions` (Start) and
/// `MatchActions` (a match), decided from the loaded detail and the caller, so the menu, the sheet and the cells
/// never guess.
extension TournamentDetailViewModel {
    /// The bracket or the standings and the matches draw once the tournament started.
    var hasMatches: Bool { !(detail?.matches.isEmpty ?? true) }

    func actions(for match: TournamentMatch) -> MatchActions {
        guard let detail else { return .none }
        return MatchActions(detail: detail, match: match, userID: identity.currentUserID, now: now())
    }

    /// The name in the match sheet; a side no feeder match has decided yet reads "TBD", as does any side before the
    /// detail loaded.
    func entryName(_ entryID: String?) -> String {
        detail?.entryName(entryID) ?? AppBranding.Tournaments.toBeDecided
    }

    /// The organiser draws the matches; registration closes with it. The backend commits before it answers, so a
    /// start whose answer was lost is read back: the players already see the bracket.
    func start() async {
        await settleWhole("Start",
                          writing: { [self] in
                              let started = try await repository.start(id: destination.id)
                              logger.info(.tournaments,
                                          "Tournament \(destination.id) started with \(started.matches.count) matches")
                              return started
                          },
                          landedWhen: { $0.tournament.status == .inProgress })
    }

    /// A side's score (`reported` until the other side agrees) or the organiser's (`confirmed` at once).
    @discardableResult
    func report(_ match: TournamentMatch, scoreA: Int, scoreB: Int) async -> Bool {
        await writeMatch("Report result", match, asking: .result(scoreA: scoreA, scoreB: scoreB)) { [self] in
            let answer = try await repository.report(id: destination.id, matchID: match.id, scoreA: scoreA, scoreB: scoreB)
            logMatch(match.id, "result \(answer.match(id: match.id)?.status.wireName ?? "unknown")")
            return answer
        }
    }

    /// Stands behind the score on screen, which the write names: a report that changed since is not confirmed unseen.
    @discardableResult
    func confirm(_ match: TournamentMatch) async -> Bool {
        guard let scoreA = match.scoreA, let scoreB = match.scoreB else { return false }
        return await writeMatch("Confirm result", match, asking: .confirmation) { [self] in
            let answer = try await repository.confirm(id: destination.id, matchID: match.id, scoreA: scoreA, scoreB: scoreB)
            logMatch(match.id, "result confirmed")
            return answer
        }
    }

    /// The organiser's other score or other walkover in place of a result that stands (`MatchActions.canCorrect`).
    @discardableResult
    func correct(_ match: TournamentMatch, _ correction: MatchCorrection) async -> Bool {
        await writeMatch("Correct result", match, asking: .correction(correction)) { [self] in
            let answer = try await repository.correct(id: destination.id, matchID: match.id, correction)
            logMatch(match.id, "result corrected")
            return answer
        }
    }

    @discardableResult
    func dispute(_ match: TournamentMatch) async -> Bool {
        await writeMatch("Dispute result", match, asking: .dispute) { [self] in
            let answer = try await repository.dispute(id: destination.id, matchID: match.id)
            logMatch(match.id, "result disputed")
            return answer
        }
    }

    @discardableResult
    func walkover(_ match: TournamentMatch, winnerEntryID: String) async -> Bool {
        await writeMatch("Walkover", match, asking: .walkover(winnerEntryID: winnerEntryID)) { [self] in
            let answer = try await repository.walkover(id: destination.id, matchID: match.id, winnerEntryID: winnerEntryID)
            logMatch(match.id, "walkover for entry \(winnerEntryID)")
            return answer
        }
    }

    /// The organiser's time and place for a match (`MatchActions.canSchedule`); the route answers the match alone, which
    /// takes its place in the detail. An empty schedule clears both.
    @discardableResult
    func schedule(_ match: TournamentMatch, _ schedule: MatchSchedule) async -> Bool {
        let done = await writeMatch("Schedule", match, asking: .schedule(schedule)) { [self] in
            let updated = try await repository.schedule(id: destination.id, matchID: match.id, schedule)
            guard let current = detail else { return try await repository.tournament(id: destination.id) }
            return current.replacing(match: updated)
        }
        // Logged after the write, not inside it: a lost answer that landed is read back and still counts once.
        if done { logMatch(match.id, schedule.isEmpty ? "schedule cleared" : "scheduled") }
        return done
    }

    /// `write` for a match: a lost answer is read off the match fetched back, and the fresh detail stands in for it when
    /// it shows the write. A refusal a stale detail earned is read back too, so the sheet offers what the backend
    /// would take by the time the popup says why not; any other failure goes on as it is.
    private func writeMatch(_ action: String,
                            _ match: TournamentMatch,
                            asking asked: MatchWrite,
                            _ work: () async throws -> TournamentDetail) async -> Bool {
        await write(action) { [self] in
            do {
                return try await work()
            } catch let error as AppError where error.leavesTournamentWriteOutcomeUnknown || error.isWorthAFreshDetail {
                guard let fresh = await readBack(after: error, match, asking: asked, action: action) else {
                    throw restated(error, for: match)
                }
                return fresh
            }
        }
    }

    /// A confirmation refused because the report changed says so only when the match now shows another score. The
    /// score the caller named still standing means another write crossed this one, which is the backend's word for
    /// a race: the gate repeats that once.
    private func restated(_ error: AppError, for match: TournamentMatch) -> AppError {
        guard error == .overtaken(.reportChanged), let current = detail?.match(id: match.id),
              current.scoreA == match.scoreA, current.scoreB == match.scoreB else { return error }
        return .tryAgain
    }

    /// The detail fetched after a match write's answer was lost or refused. After a lost answer it is the write's
    /// answer when the match shows the write as the caller's. Otherwise, and after any refusal (the backend's word
    /// that nothing changed), the fresh detail still replaces the stale one, so the screen and the lists agree with
    /// the backend before the popup, and `nil` sends the error on; a failed read leaves the screen as it was, and
    /// one that finds the tournament gone says so.
    private func readBack(after error: AppError,
                          _ match: TournamentMatch,
                          asking asked: MatchWrite,
                          action: String) async -> TournamentDetail? {
        guard let fresh = try? await detailReadBack() else {
            logger.warning(.tournaments, "Could not read tournament \(destination.id) back after \(error) on match \(match.id)")
            return nil
        }
        guard error.leavesTournamentWriteOutcomeUnknown,
              let callerID = identity.currentUserID, let current = fresh.match(id: match.id),
              asked.landed(on: current, callerID: callerID) else {
            accept(fresh)
            return nil
        }
        logger.info(.tournaments,
                    "\(action) landed for match \(match.id) of tournament \(destination.id) despite \(error); nothing to report")
        return fresh
    }

    /// The write's answer replaces the detail; a completion is worth a line of its own.
    @discardableResult
    private func write(_ action: String, _ write: () async throws -> TournamentDetail) async -> Bool {
        await perform(action) { [self] in
            let wasOver = tournament?.status.isOver ?? false
            let fresh = try await write()
            accept(fresh)
            if fresh.tournament.status == .completed, !wasOver {
                logger.info(.tournaments, "Tournament \(fresh.id) completed")
            }
        }
    }

    private func logMatch(_ matchID: String, _ outcome: String) {
        logger.info(.tournaments, "Match \(matchID) of tournament \(destination.id): \(outcome)")
    }
}
