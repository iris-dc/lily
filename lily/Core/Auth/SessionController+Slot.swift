import Foundation

/// The one authentication slot and the request behind it. Amplify runs its calls one after another on a queue
/// of its own and hears no cancellation, so a request the pool was asked stays out until URLSession ends it
/// (`AppConfig.Cognito.maxRetryCount`), whatever the form does meanwhile. The rules that follow from that: one
/// request is on its way at a time, a repeat of it joins it, a different one waits behind it, and one that was
/// given up while it waited is never sent.
extension SessionController {
    /// Runs `attempt` as `request`, holding the single authentication slot; `busy` without a popup when another
    /// caller holds it. A `request` equal to the one still on its way waits for that answer instead of asking
    /// again. Past the step's deadline (`AppConfig.Auth.stepDeadline(for:)`) the slot is given back, the popup
    /// says the answer is taking long and the caller hears `busy`; the request stays out, and what it answers
    /// still counts (a sign-in signs in, a refusal is shown) unless the user leaves its step meanwhile
    /// (`dropUnansweredAttempt()`, a different request). Whatever the provider, a request that waits its turn
    /// behind a sign-out or an earlier request is held to `AppConfig.Auth.stepDeadline` until it is sent: past
    /// it the slot is given back the same way, and the request is never sent. A caller that went away (a
    /// dismissed form, a step that was switched) hears nothing and gives the slot back at once: its request's
    /// answer is dropped, and the next request waits its turn behind it. An answer that lands in the deadline's
    /// own turn is the caller's all the same.
    func authenticating<Outcome: Sendable>(_ request: AuthRequest,
                                           busy: Outcome,
                                           _ attempt: @escaping () async -> Outcome) async -> Outcome {
        guard authenticatingProvider == nil else {
            logger.debug(.auth, "Ignored authentication via \(request.provider.rawValue): another attempt is in progress")
            return busy
        }
        authenticatingProvider = request.provider
        defer { authenticatingProvider = nil }
        let flight = flightToJoin(for: request) ?? launch(request, busy: busy, attempt)
        let work = flight.work
        let answered = await withTaskCancellationHandler {
            await answers(flight)
        } onCancel: {
            work.cancel()
        }
        guard answered || hasEnded(flight) else {
            release(flight)
            return busy
        }
        return await work.value as? Outcome ?? busy
    }

    /// The user left the step (went back, closed the form, chose to browse): a request still out with nobody
    /// waiting for it has its answer dropped when it comes, and one still waiting its turn is never sent.
    func dropUnansweredAttempt() {
        guard authenticatingProvider == nil, let flight, !flight.work.isCancelled else { return }
        logger.info(.auth, "The \(flight.request) request still out is dropped: its step was left")
        flight.work.cancel()
    }

    /// A session is being ended: a request still out signs nobody in when it answers, whether or not a caller
    /// waits for it, and one still waiting its turn is never sent.
    func giveUpAttemptStillOut() {
        guard let flight, !flight.work.isCancelled else { return }
        logger.info(.auth, "The \(flight.request) request still out is given up: a session is ending")
        flight.work.cancel()
    }

    /// Whether the pool's answer still has someone to hear it: a caller waiting on the request, which was not
    /// dropped. For an attempt to ask of itself, from inside its run.
    var answerIsHeard: Bool {
        authenticatingProvider != nil && !Task.isCancelled
    }

    /// The request still on its way when `request` repeats it.
    private func flightToJoin(for request: AuthRequest) -> AuthFlight? {
        guard let flight, flight.request == request, !flight.work.isCancelled else { return nil }
        logger.info(.auth, "The \(request) request is still on its way: waiting for its answer, not asking again")
        return flight
    }

    /// Starts `request` behind whatever has not ended yet, a sign-out in flight included, so the pool is never
    /// asked two things at once and nobody signs in while a session is being ended. What is still out is no
    /// longer what the user asked for: its answer is dropped. The new request is sent only if nobody gave it
    /// up while it waited its turn.
    private func launch<Outcome: Sendable>(_ request: AuthRequest,
                                           busy: Outcome,
                                           _ attempt: @escaping () async -> Outcome) -> AuthFlight {
        let earlier = flight?.work
        earlier?.cancel()
        let id = UUID()
        let work = Task<any Sendable, Never> {
            _ = await earlier?.value
            await self.signOutInFlightEnds()
            defer { self.endFlight(id) }
            guard !Task.isCancelled else {
                self.logger.info(.auth, "The \(request) request was given up while it waited its turn: never sent")
                return busy
            }
            self.sentFlight = id
            return await attempt()
        }
        let launched = AuthFlight(id: id, request: request, work: work, waitsItsTurn: earlier != nil || isSigningOut)
        flight = launched
        return launched
    }

    private func endFlight(_ id: UUID) {
        if sentFlight == id { sentFlight = nil }
        if flight?.id == id { flight = nil }
    }

    /// Whether `flight` has run to its end. Only the caller holding the slot starts a flight, so while it
    /// holds the slot a flight that is no longer the session's has ended.
    private func hasEnded(_ flight: AuthFlight) -> Bool {
        self.flight?.id != flight.id
    }

    /// Whether `flight` ended while its caller waited: within its deadline and before the caller went away. A
    /// step with a deadline of its own is held to it from the start. One without is waited for to its end once
    /// it is sent, and held to the same deadline for its turn alone when it was made behind something. The
    /// request hears no cancellation and goes on either way; the wait for it must not, or a form that was
    /// closed would hold the slot until its deadline.
    private func answers(_ flight: AuthFlight) async -> Bool {
        let ownDeadline = AppConfig.Auth.stepDeadline(for: flight.request.provider)
        let deadline = ownDeadline ?? (flight.waitsItsTurn ? AppConfig.Auth.stepDeadline : nil)
        let work = flight.work
        let (outcomes, outcome) = AsyncStream.makeStream(of: Bool.self)
        let answer = Task {
            _ = await work.value
            outcome.yield(true)
        }
        let timer = Task { [sleep] in
            guard let deadline, (try? await sleep(deadline)) != nil else { return }
            guard ownDeadline != nil || self.sentFlight != flight.id else { return }
            outcome.yield(false)
        }
        defer {
            answer.cancel()
            timer.cancel()
        }
        // The stream ends with nothing said only when the waiting task is cancelled: the caller went away.
        for await answered in outcomes { return answered }
        return false
    }

    /// The wait ended without an answer: the deadline passed, or the caller went away. A request the pool was
    /// asked stays out, for a repeat to join or to land by itself; one still waiting its turn is taken back,
    /// never to be sent. The popup says so once, unless the caller is gone: then nobody is there to read it,
    /// and the answer is dropped.
    private func release(_ flight: AuthFlight) {
        let via = "via \(flight.request.provider.rawValue)"
        guard !Task.isCancelled else {
            logger.info(.auth, "Authentication \(via) given up with its form")
            return
        }
        let isOut = sentFlight == flight.id
        if !isOut { flight.work.cancel() }
        let fate = "the \(flight.request) request \(isOut ? "stays out" : "was never sent")"
        logger.warning(.auth, "Authentication \(via) released: no answer within the deadline, \(fate)")
        errorCenter.report(flight.request.unansweredError)
    }
}
