import Testing
@testable import lily

@MainActor
struct LostRaceTests {
    private let logger = SpyLogger()

    @Test func aFirstSuccessAnswersWithoutARetryOrALogLine() async throws {
        let script = ScriptedAttempt([.success(7)])

        let value = try await attempt(script)

        #expect(value == 7)
        #expect(script.attempts == 1)
        #expect(logger.messages(in: .events).isEmpty)
    }

    @Test func aLostRaceIsRepeatedOnceAndLoggedOnce() async throws {
        let script = ScriptedAttempt([.failure(AppError.tryAgain), .success(7)])

        let value = try await attempt(script)

        #expect(value == 7)
        #expect(script.attempts == 2)
        #expect(logger.messages(in: .events, at: .info) == ["Join for event e lost a race; retrying once"])
    }

    @Test func aSecondLostRaceIsThrown() async {
        let script = ScriptedAttempt([.failure(AppError.tryAgain), .failure(AppError.tryAgain)])

        let error = await thrown { try await attempt(script) }

        #expect(error as? AppError == AppError.tryAgain)
        #expect(script.attempts == 2)
        #expect(logger.messages(in: .events, at: .info).count == 1)
    }

    @Test func anotherRefusalOnTheFirstAttemptIsThrownWithoutARetry() async {
        let script = ScriptedAttempt([.failure(AppError.eventFull)])

        let error = await thrown { try await attempt(script) }

        #expect(error as? AppError == AppError.eventFull)
        #expect(script.attempts == 1)
        #expect(logger.messages(in: .events).isEmpty)
    }

    @Test func anotherRefusalOnTheSecondAttemptIsThrown() async {
        let script = ScriptedAttempt([.failure(AppError.tryAgain), .failure(AppError.eventFull)])

        let error = await thrown { try await attempt(script) }

        #expect(error as? AppError == AppError.eventFull)
        #expect(script.attempts == 2)
    }

    @Test func cancellationPassesThroughUntouched() async {
        let script = ScriptedAttempt([.failure(CancellationError())])

        let error = await thrown { try await attempt(script) }

        #expect(error is CancellationError)
        #expect(script.attempts == 1)
        #expect(logger.messages(in: .events).isEmpty)
    }

    @Test func theSecondAttemptWaitsForThePause() async throws {
        let script = ScriptedAttempt([.failure(AppError.tryAgain), .success(7)])
        let sleep = HeldSleep()

        let run = Task { [logger] in
            try await LostRace.attemptTwice(delay: .milliseconds(400),
                                            sleep: { [sleep] in try await sleep.sleep(for: $0) },
                                            logger: logger,
                                            category: .events,
                                            retrying: "Join for event e",
                                            { try script.next() })
        }
        await settle(until: { sleep.held == [.milliseconds(400)] })
        #expect(script.attempts == 1)

        sleep.release()
        let value = try await run.value

        #expect(value == 7)
        #expect(script.attempts == 2)
    }

    /// `TRY_AGAIN` with a `Retry-After`: an earlier request of the same write still holds it. The one repeat comes
    /// after exactly that wait, not after the lost race's short pause.
    @Test func aRefusalThatNamesItsWaitIsRepeatedOnceAfterIt() async throws {
        let script = ScriptedAttempt([.failure(AppError.tryAgainLater(retryAfter: 4)), .success(7)])
        let sleep = HeldSleep()

        let run = Task { try await attempt(script, delay: .milliseconds(400), sleep: sleep) }
        await settle(until: { sleep.held == [.seconds(4)] })
        #expect(script.attempts == 1, "nothing is asked again before the wait is over")

        sleep.release()

        #expect(try await run.value == 7)
        #expect(script.attempts == 2 && sleep.requested == [.seconds(4)])
        let line = "Join for event e is held by an earlier request; retrying once in 4 s"
        #expect(logger.messages(in: .events, at: .info) == [line])
    }

    /// The bound is in: a wait of exactly `tryAgainLaterMaxWait` is sat out.
    @Test func theLongestWaitSatOutIsTheBounds() async throws {
        let bound = AppConfig.API.tryAgainLaterMaxWait
        let script = ScriptedAttempt([.failure(AppError.tryAgainLater(retryAfter: bound)), .success(7)])
        let sleep = HeldSleep()

        let run = Task { try await attempt(script, sleep: sleep) }
        await settle(until: { sleep.held == [.seconds(bound)] })
        sleep.release()

        #expect(bound == 15)
        #expect(try await run.value == 7)
    }

    /// Past the bound nothing is waited for and nothing repeated: the write fails at once, as a second lost race does.
    @Test func aWaitPastTheBoundFailsTheWriteWithoutWaiting() async {
        let refusal = AppError.tryAgainLater(retryAfter: AppConfig.API.tryAgainLaterMaxWait + 1)
        let script = ScriptedAttempt([.failure(refusal), .success(7)])
        let sleep = HeldSleep()

        let error = await thrown { try await attempt(script, sleep: sleep) }

        #expect(error as? AppError == refusal)
        #expect(script.attempts == 1 && sleep.requested.isEmpty && logger.messages(in: .events).isEmpty)
    }

    /// A wait that is none (a negative, minus infinity, not a number) is not waited out either, and nothing is
    /// counted or slept that could trap on it.
    @Test func aWaitThatIsNoneFailsTheWriteWithoutWaiting() async {
        for retryAfter in [-1, -.infinity, .nan, .infinity, 1e30] as [Double] {
            let script = ScriptedAttempt([.failure(AppError.tryAgainLater(retryAfter: retryAfter)), .success(7)])
            let sleep = HeldSleep()

            let error = await thrown { try await attempt(script, sleep: sleep) }

            if case .tryAgainLater? = error as? AppError {} else { Issue.record("\(retryAfter): \(String(describing: error))") }
            #expect(script.attempts == 1 && sleep.requested.isEmpty, "\(retryAfter)")
        }
        #expect(logger.messages(in: .events).isEmpty)
    }

    /// One repeat, whatever the second answer: still held, it is thrown with the wait it names now.
    @Test func aWriteStillHeldAfterTheWaitIsThrown() async {
        let still = AppError.tryAgainLater(retryAfter: 2)
        let script = ScriptedAttempt([.failure(AppError.tryAgainLater(retryAfter: 3)), .failure(still), .success(7)])

        let error = await thrown {
            try await LostRace.attemptTwice(delay: .zero,
                                            sleep: { _ in },
                                            logger: logger,
                                            category: .events,
                                            retrying: "Join for event e",
                                            { try script.next() })
        }

        #expect(error as? AppError == still)
        #expect(script.attempts == 2 && logger.messages(in: .events, at: .info).count == 1)
    }

    /// Without the header nothing changed: the short pause, one repeat.
    @Test func aRefusalWithoutAWaitKeepsTheShortPause() async throws {
        let script = ScriptedAttempt([.failure(AppError.tryAgain), .success(7)])
        let sleep = HeldSleep()

        let run = Task { try await attempt(script, delay: .milliseconds(400), sleep: sleep) }
        await settle(until: { sleep.held == [.milliseconds(400)] })
        sleep.release()

        #expect(try await run.value == 7)
        #expect(logger.messages(in: .events, at: .info) == ["Join for event e lost a race; retrying once"])
    }

    /// A cancelled wait ends the write: the repeat is never made.
    @Test func aCancelledWaitMakesNoRepeat() async {
        let script = ScriptedAttempt([.failure(AppError.tryAgainLater(retryAfter: 4)), .success(7)])
        let sleep = HeldSleep()

        let run = Task { try await attempt(script, sleep: sleep) }
        await settle(until: { sleep.held == [.seconds(4)] })
        run.cancel()

        let result = await run.result
        #expect(throws: CancellationError.self) { try result.get() }
        #expect(script.attempts == 1)
    }

    private func attempt(_ script: ScriptedAttempt, delay: Duration = .zero, sleep: HeldSleep) async throws -> Int {
        try await LostRace.attemptTwice(delay: delay,
                                        sleep: { [sleep] in try await sleep.sleep(for: $0) },
                                        logger: logger,
                                        category: .events,
                                        retrying: "Join for event e",
                                        { try script.next() })
    }

    /// The call every case makes: no pause, the events category and the wording the event detail uses.
    private func attempt(_ script: ScriptedAttempt) async throws -> Int {
        try await LostRace.attemptTwice(delay: .zero, logger: logger, category: .events, retrying: "Join for event e") {
            try script.next()
        }
    }

    private func thrown(_ work: () async throws -> Int) async -> (any Error)? {
        do {
            _ = try await work()
            return nil
        } catch {
            return error
        }
    }
}
