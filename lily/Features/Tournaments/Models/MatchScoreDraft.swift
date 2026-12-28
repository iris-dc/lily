import Foundation

/// The two typed scores of the match sheet and what keeps Report, Record or Correct disabled: both must parse within
/// `AppConfig.Tournaments.scoreRange`, and a tied score passes only where the tournament permits draws.
nonisolated struct MatchScoreDraft: Equatable, Sendable {
    var scoreA: String
    var scoreB: String

    /// A reported score is the starting point for the organiser's record or a side's correction; a pending match or no
    /// match opens empty.
    init(match: TournamentMatch?) {
        scoreA = match?.scoreA.map(String.init) ?? ""
        scoreB = match?.scoreB.map(String.init) ?? ""
    }

    /// Both scores as numbers within the range, `nil` while either is blank, not a number or out of range.
    var parsed: (a: Int, b: Int)? {
        let range = AppConfig.Tournaments.scoreRange
        guard let a = Self.number(scoreA), let b = Self.number(scoreB), range.contains(a), range.contains(b) else {
            return nil
        }
        return (a, b)
    }

    /// A typed score as a number: decimal digits alone, in whatever script the keyboard writes them (a number pad
    /// follows the keyboard's numerals, and `Int` reads the ASCII ones only). `nil` for a blank field, any other
    /// character, or a number past what a score may be.
    private static func number(_ text: String) -> Int? {
        guard !text.isEmpty else { return nil }
        let limit = AppConfig.Tournaments.scoreRange.upperBound
        var value = 0
        for character in text {
            guard let digit = character.wholeNumberValue, digit < 10, value <= limit else { return nil }
            value = value * 10 + digit
        }
        return value
    }

    /// A tied score where the tournament allows none; an unparsed pair is no draw.
    func isDisallowedDraw(permitsDraws: Bool) -> Bool {
        guard let scores = parsed else { return false }
        return scores.a == scores.b && !permitsDraws
    }

    /// Whether the typed pair is the confirmed score the match holds: nothing for a correction to change.
    func restates(_ match: TournamentMatch) -> Bool {
        guard let scores = parsed else { return false }
        return MatchCorrection.score(scoreA: scores.a, scoreB: scores.b).isStanding(on: match)
    }

    func canSubmit(permitsDraws: Bool) -> Bool {
        parsed != nil && !isDisallowedDraw(permitsDraws: permitsDraws)
    }
}
