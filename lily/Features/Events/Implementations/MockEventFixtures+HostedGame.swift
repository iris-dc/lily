import Foundation

#if DEBUG
/// The game the mock caller hosts, when a launch asks for one: still ahead (`-mock-hosted-game`), or begun an hour
/// ago (`-mock-begun-game`), which the mock's clock, fixed at the launch, never makes of a game by itself.
nonisolated enum MockHostedGame: Equatable, Sendable {
    case upcoming
    case begun

    init?(arguments: [String]) {
        if arguments.contains(AppConfig.LaunchArguments.mockBegunGame) {
            self = .begun
        } else if arguments.contains(AppConfig.LaunchArguments.mockHostedGame) {
            self = .upcoming
        } else {
            return nil
        }
    }
}

/// The hosted-game fixture: one game the caller hosts with three other people in it, so the host's side of
/// "Who's in" (taking somebody out) and the edit of a game that began can be walked. The mock's one actor otherwise
/// hosts only what they create, and nobody else ever joins that.
nonisolated extension MockEventFixtures {
    static let hostedGameID = "mock-event-hosted"

    static func hostedGame(_ kind: MockHostedGame = .upcoming, now: Date, hostUserId: String) -> SportEvent {
        SportEvent(id: hostedGameID,
                   title: "Thursday futsal",
                   type: .football,
                   startsAt: now.addingTimeInterval((kind == .begun ? -begunGameHoursAgo : hostedGameStartHours) * .hour),
                   location: EventLocation(name: "Sporthalle Wedding", coordinate: .aroundMockCenter(lat: 0.9, lon: -0.4)),
                   capacity: 10,
                   participantCount: hostedGamePlayers,
                   hostName: AppBranding.Events.Create.mockHostName,
                   hostUserId: hostUserId,
                   isJoined: true,
                   description: "Indoor five-a-side, bibs provided.")
    }

    private static let hostedGameStartHours = 50.0
    private static let begunGameHoursAgo = 1.0
    /// The host and three others.
    private static let hostedGamePlayers = 4
}
#endif
