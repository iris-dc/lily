import Foundation

/// The reviews of a mock run: as many per coach as the fixture's star counts say, newest first. Marta's four newest
/// are the ones the plan quotes; the rest are short lines from a pool, some without a text, so her page has a
/// second page to load.
nonisolated extension MockCoachFixtures {
    /// The people behind the reviews the plan does not quote.
    static let reviewers = ["Noor", "Luca", "Ines", "Priya", "Tom", "Sam", "Aiko", "Dev", "Hana", "Ben", "Olga", "Karim"]

    /// A review the plan quotes.
    nonisolated private struct Quoted {
        let author: String
        let stars: Int
        let text: String
        let tags: [ReviewTag]
        let daysAgo: Double
    }

    private static let martaQuoted = [
        Quoted(author: "Piotr",
               stars: 5,
               text: "Fixed my serve toss in one session. Clear and patient.",
               tags: [.clearExplanations, .punctual],
               daysAgo: 4),
        Quoted(author: "Sara",
               stars: 5,
               text: "Great drills, and the video at the end is gold.",
               tags: [.greatDrills],
               daysAgo: 8),
        Quoted(author: "Mia",
               stars: 4,
               text: "Very good, the court was a bit hard to find.",
               tags: [.clearExplanations, .goodValue],
               daysAgo: 11),
        Quoted(author: "Felix", stars: 5, text: "Best coach I have had in Berlin.", tags: [.greatDrills, .punctual], daysAgo: 15),
    ]
    /// What the pool says with each number of stars; `nil` is a review of stars alone.
    private static let pooledTexts: [Int: [String?]] = [
        5: ["Exactly what I needed.", nil, "Patient and precise. Booked again.", nil, "Great session, see you next week."],
        4: ["Good session, a little short for everything I wanted.", nil],
        3: ["Fine, but we started late."],
        2: ["Not the right level for me."],
        1: ["Did not work for me."],
    ]
    private static let pooledTags: [[ReviewTag]] = [[.punctual], [.clearExplanations, .friendly], [], [.motivating],
                                                    [.greatDrills, .goodValue]]
    private static let topStars = 5
    /// The first pooled review is this old, each next one this much older.
    private static let pooledFirstDaysAgo = 20.0
    private static let pooledSpacingDays = 6.0

    /// Every coach's reviews, newest first, by coach id.
    static func reviews(now: Date) -> [String: [CoachReview]] {
        Dictionary(uniqueKeysWithValues: templates.map { ($0.id, reviews(of: $0, now: now)) })
    }

    private static func reviews(of coach: Template, now: Date) -> [CoachReview] {
        let quoted = coach.id == martaID ? martaQuoted : []
        let pooled = pooledStars(coach.stars, without: quoted.map(\.stars))
        let first = quoted.enumerated().map { index, review in
            CoachReview(id: reviewID(coach, index),
                        coachId: coach.id,
                        authorId: personID(review.author),
                        authorName: review.author,
                        stars: review.stars,
                        tags: review.tags,
                        text: review.text,
                        offerName: coach.offers[index % coach.offers.count].name,
                        createdAt: now - review.daysAgo * .day)
        }
        let rest = pooled.enumerated().map { index, stars in
            let author = reviewers[index % reviewers.count]
            let texts = pooledTexts[stars] ?? [nil]
            return CoachReview(id: reviewID(coach, quoted.count + index),
                               coachId: coach.id,
                               authorId: personID(author),
                               authorName: author,
                               stars: stars,
                               tags: stars == topStars ? pooledTags[index % pooledTags.count] : [],
                               text: texts[index % texts.count],
                               offerName: coach.offers[index % coach.offers.count].name,
                               createdAt: now - (pooledFirstDaysAgo + Double(index) * pooledSpacingDays) * .day)
        }
        return first + rest
    }

    /// The stars of the pooled reviews: what the counts leave once the quoted ones are taken out, the five-star
    /// ones with the rarer verdicts spread evenly among them.
    private static func pooledStars(_ distribution: [Int], without quoted: [Int]) -> [Int] {
        var left = distribution
        for stars in quoted where left.indices.contains(stars - 1) { left[stars - 1] -= 1 }
        var list = Array(repeating: topStars, count: max(left[topStars - 1], 0))
        let rare = (1..<topStars).reversed().flatMap { Array(repeating: $0, count: max(left[$0 - 1], 0)) }
        for (index, stars) in rare.enumerated() {
            list.insert(stars, at: min(list.count, (index + 1) * (list.count + 1) / (rare.count + 1)))
        }
        return list
    }

    /// Newest first: the lower the number, the newer the review.
    private static func reviewID(_ coach: Template, _ index: Int) -> String {
        String(format: "%@-review-%03d", coach.id, index + 1)
    }
}
