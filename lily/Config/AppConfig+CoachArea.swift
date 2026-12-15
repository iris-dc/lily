import Foundation

nonisolated extension AppConfig.Coaches {
    /// The decimals of a degree a coach's spot is kept to while they name no venue: the backend stores the centre
    /// of an area, about a kilometre coarse, and a venue's own spot as it came.
    static let areaDecimals = 2
    /// The step, in meters, in which the distance to a coach without a venue is said: a finer figure would say
    /// more than the coarse spot does.
    static let areaDistanceStepMeters: Double = 1_000
}
