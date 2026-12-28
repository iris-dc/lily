import Foundation

/// The one send of a new event, group or tournament. `clientID` travels with every attempt, so a repeat after a lost
/// answer finds what the backend already stored instead of creating a second one. A `TRY_AGAIN` is repeated once like
/// every other write (`LostRace`). A failure that leaves the outcome unknown (`leavesOutcomeUnknown`: a 500 or a lost
/// connection; the backend commits before it answers) is settled by looking the thing up under that id: ours (`isOurs`)
/// means the create landed and nothing is shown, `notFound` means it did not, anyone else's or a failed lookup keeps the
/// failure. A `*_ID_REUSED` (`.createIdReused`: our earlier create landed with other details and its answer was lost)
/// sends the draft as an update under the same id, so the one stored item carries every field the PUT carries (a caller
/// logs what its PUT cannot). The same update follows a lookup that finds ours after an earlier attempt went out with
/// other details and nobody learned what became of it (`details`): the item found may be that attempt's. Every kept
/// failure goes to `report`, logged at warning when `isExpected` names it a product state the screen shows, else at
/// error; a cancellation (the sheet was dismissed) stays quiet.
struct CreateFlow<Created: Identifiable> where Created.ID == String {
    /// The thing in log lines, lower-case ("event").
    let noun: String
    let category: LogCategory
    let logger: any Logging
    let tryAgainDelay: Duration
    var sleep: Sleep = systemSleep
    let report: (any Error) -> Void
    var isExpected: (AppError) -> Bool = { _ in false }
    let leavesOutcomeUnknown: (AppError) -> Bool
    let notFound: AppError
    let lookup: (String) async throws -> Created
    let isOurs: (Created) -> Bool
    /// What the attempts whose outcome stayed unknown sent, for the life of the form that holds this flow.
    private let unsettled = UnsettledAttempts()

    /// A submit by a caller that settles an edited draft itself: no attempt's details are compared.
    func submit(clientID: String,
                describing describe: (Created) -> String,
                send: () async throws -> Created,
                update: () async throws -> Created) async -> Created? {
        await submit(clientID: clientID, details: SameDetails(), describing: describe, send: send, update: update)
    }

    /// Answers what was created, updated, sent or found landed, or `nil` after a reported failure or a cancellation.
    /// `details` is what this attempt sends, as the backend would compare it (the draft); `describe` gives the
    /// success line its tail ("(8 spots) in group g"), ids only.
    func submit<Details: Equatable>(clientID: String,
                                    details: Details,
                                    describing describe: (Created) -> String,
                                    send: () async throws -> Created,
                                    update: () async throws -> Created) async -> Created? {
        do {
            let created = try await attemptTwice("Create", clientID, send)
            logger.info(category, "\(noun.capitalized) created \(created.id) \(describe(created))")
            return created
        } catch AppError.createIdReused {
            return await updated(clientID, update)
        } catch {
            guard !AppError.isCancellation(error) else { return nil }
            let message = "Create failed for \(noun) \(clientID): \(error)"
            if let refusal = error as? AppError, isExpected(refusal) || refusal.isRefusalOfAnyWrite {
                logger.warning(category, message)
            } else {
                logger.error(category, message)
            }
            switch await standing(of: clientID, despite: error) {
            case .landed(let landed):
                // What was found may be an earlier attempt's, stored with what that one sent.
                if unsettled.holdsOther(than: details) { return await updated(clientID, update) }
                logger.info(category, "Create landed for \(noun) \(landed.id) despite \(error)")
                return landed
            case .unknown:
                unsettled.note(details)
            case .notLanded:
                break
            }
            report(error)
            return nil
        }
    }

    /// Laurel refuses to answer the old body under a reused id, so every field the PUT carries goes onto the one stored
    /// item.
    private func updated(_ clientID: String, _ update: () async throws -> Created) async -> Created? {
        logger.warning(category, "Create of \(noun) \(clientID) was repeated with other details; updating it")
        do {
            let updated = try await attemptTwice("Update", clientID, update)
            logger.info(category, "\(noun.capitalized) \(updated.id) updated with the latest details")
            return updated
        } catch {
            guard !AppError.isCancellation(error) else { return nil }
            logger.error(category, "Update after a reused id failed for \(noun) \(clientID): \(error)")
            report(error)
            return nil
        }
    }

    private func attemptTwice(_ verb: String, _ clientID: String, _ attempt: () async throws -> Created) async throws -> Created {
        try await LostRace.attemptTwice(delay: tryAgainDelay,
                                        sleep: sleep,
                                        logger: logger,
                                        category: category,
                                        retrying: "\(verb) \(noun) \(clientID)",
                                        attempt)
    }

    /// What became of a create that failed: landed (the backend holds the caller's item under `clientID`), not
    /// landed (a refusal, nothing under the id, or somebody else's item there), or still unknown (the lookup
    /// failed too).
    private enum Standing {
        case landed(Created), notLanded, unknown
    }

    private func standing(of clientID: String, despite error: any Error) async -> Standing {
        guard let appError = error as? AppError, leavesOutcomeUnknown(appError) else { return .notLanded }
        do {
            let stored = try await lookup(clientID)
            return isOurs(stored) ? .landed(stored) : .notLanded
        } catch let lookupError as AppError where lookupError == notFound {
            logger.debug(category, "No \(noun) of ours under \(clientID); the create did not land")
            return .notLanded
        } catch {
            if !AppError.isCancellation(error) {
                logger.warning(category, "Could not check whether \(noun) \(clientID) landed after \(appError)")
            }
            return .unknown
        }
    }
}

/// What a form's attempts sent while nobody learned what became of them, each kept as the question "is this what
/// it sent?", so the flow needs to know nothing of a draft but that it compares.
final class UnsettledAttempts {
    private var sent: [(Any) -> Bool] = []

    func note<Details: Equatable>(_ details: Details) {
        guard !sent.contains(where: { $0(details) }) else { return }
        sent.append { ($0 as? Details) == details }
    }

    /// Whether an attempt went out with anything else than `details`.
    func holdsOther<Details: Equatable>(than details: Details) -> Bool {
        sent.contains { !$0(details) }
    }
}

/// The details of a caller that names none: every attempt's are the same.
private struct SameDetails: Equatable {}
