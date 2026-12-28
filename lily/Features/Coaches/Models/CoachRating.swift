import Foundation

/// A coach's reviews in numbers: how many, their mean and how many gave each number of stars.
nonisolated struct CoachRating: Hashable, Codable, Sendable {
    let count: Int
    /// The mean to one decimal, halves up; absent while nobody reviewed.
    let average: Double?
    /// `distribution[i]` counts the reviews with `i + 1` stars; five entries.
    let distribution: [Int]

    static let none = CoachRating(distribution: Array(repeating: 0, count: AppConfig.Coaches.starsRange.count))
    private static let tenths = 10

    init(count: Int, average: Double?, distribution: [Int]) {
        self.count = count
        self.average = average
        self.distribution = distribution
    }

    /// The aggregate of a distribution, by the backend's arithmetic.
    init(distribution: [Int]) {
        let total = distribution.reduce(0, +)
        let sum = distribution.enumerated().reduce(0) { $0 + ($1.offset + 1) * $1.element }
        // Half up in whole tenths, with integers, so 4.55 never lands on the wrong side of a binary fraction.
        let average = total >= 1 ? Double((sum * Self.tenths * 2 + total) / (total * 2)) / Double(Self.tenths) : nil
        self.init(count: total, average: average, distribution: distribution)
    }

    var hasReviews: Bool { count >= 1 }

    /// The rating with one more review of `stars`; stars outside the scale change nothing.
    func adding(stars: Int) -> CoachRating {
        guard distribution.indices.contains(stars - 1) else { return self }
        var next = distribution
        next[stars - 1] += 1
        return CoachRating(distribution: next)
    }

    /// The rating with one review of `stars` fewer; nothing changes where none gave them.
    func removing(stars: Int) -> CoachRating {
        guard distribution.indices.contains(stars - 1), distribution[stars - 1] >= 1 else { return self }
        var next = distribution
        next[stars - 1] -= 1
        return CoachRating(distribution: next)
    }

    /// The share of the reviews that gave `stars`, for the distribution bars; nothing while nobody reviewed.
    func share(of stars: Int) -> Double {
        guard hasReviews, distribution.indices.contains(stars - 1) else { return 0 }
        return Double(distribution[stars - 1]) / Double(count)
    }
}
