import Foundation

#if DEBUG
/// The mock side of `GroupRepositories`, split from `AppDependencies+Groups.swift` under the file-length limit.
extension GroupRepositories {
    /// The mocks that share one group and one tournament instance; split out of `mock` for its body-length limit.
    private struct DataMocks {
        let groups: MockGroupRepository
        let tournaments: MockTournamentRepository
        let inbox: MockInboxRepository
        let moderation: MockModerationRepository
        let tournamentInvites: MockTournamentInviteRepository
        let eventInvites: MockEventInviteRepository
        let invites: MockInviteRepository
        let groupChats: MockGroupChatRepository
    }

    private static func makeDataMocks(identity: any IdentityProvider,
                                      logger: any Logging,
                                      events: MockEventRepository,
                                      coaching: MockCoachRepository?,
                                      deletedFixtures: Bool) -> DataMocks {
        let groups = MockGroupRepository(identity: identity, logger: logger)
        // The event mock was built before the group mock exists; close the loop so its writes reach the rooms.
        events.rooms = groups
        let tournaments = MockTournamentRepository(groups: groups,
                                                   identity: identity,
                                                   logger: logger,
                                                   deletedFixtures: deletedFixtures)
        let inbox = MockInboxRepository(groups: groups,
                                        tournaments: tournaments,
                                        events: events,
                                        identity: identity,
                                        logger: logger,
                                        deletedUser: deletedFixtures,
                                        bookingNotices: bookingNotices(of: coaching),
                                        coaching: coaching)
        // The inbox hides what a blocked person sent, as the backend's page does.
        let moderation = MockModerationRepository(logger: logger, reviews: coaching, people: groups, events: events)
        inbox.blockedUsers = { moderation.blocked }
        // Mine leaves out the conversation with a blocked person, as the backend's listing does.
        groups.blockedUsers = { moderation.blocked }
        return DataMocks(groups: groups,
                         tournaments: tournaments,
                         inbox: inbox,
                         moderation: moderation,
                         tournamentInvites: MockTournamentInviteRepository(groups: groups,
                                                                           tournaments: tournaments,
                                                                           events: events,
                                                                           identity: identity,
                                                                           logger: logger),
                         eventInvites: MockEventInviteRepository(groups: groups,
                                                                 events: events,
                                                                 identity: identity,
                                                                 logger: logger),
                         invites: MockInviteRepository(groups: groups, events: events, identity: identity, logger: logger),
                         groupChats: MockGroupChatRepository(groups: groups,
                                                             events: events,
                                                             identity: identity,
                                                             logger: logger))
    }

    /// The inbox's notices about bookings and packs, written from what the coaches world holds as it starts;
    /// none without one.
    private static func bookingNotices(of coaching: MockCoachRepository?) -> [InboxItem] {
        guard let coaching else { return [] }
        return MockInboxFixtures.bookingNotices(coaches: coaching.storedCoaches,
                                                bookings: coaching.storedBookings,
                                                packs: coaching.storedPacks,
                                                now: coaching.now())
    }

    /// The invite mocks read the group mock's rosters and the event mock's games (whom the caller can reach), the
    /// group chat mock makes its chats there, the inbox mock admits
    /// into its groups, enters the tournament
    /// mock's tournaments and joins the event mock's games, the event mock mirrors every create and participation into
    /// the group mock's rooms, the chat mock reads the rosters and the user mock builds profiles from them (and the shared
    /// history from the event and tournament mocks, the caller's own bio from the profile mock), so they share one
    /// group instance (and the two tournament mocks one tournament instance); the chat mock echoes over the one
    /// in-memory bus the controller subscribes to, and the chat mock, the uploader and the loader's session share one
    /// attachment store. `mockPicker` swaps the system pickers for the bundled photo, clip and document
    /// (`-mock-attachment-picker`); `deletedFixtures` makes the chat, tournament, inbox (and, built by the
    /// caller, event) mocks serve the deleted-flagged fixtures (`-mock-deleted-user`). `coaching` is the coaches
    /// world, when the run has one: the inbox carries its booking notices and files what the world earns the
    /// caller later, a conversation with a coach or a client the request's card, and a report of a review is
    /// judged against its reviews. A report of a profile photo is judged against the group mock's people.
    static func mock(identity: any IdentityProvider,
                     logger: any Logging,
                     events: MockEventRepository,
                     profiles: MockProfileRepository,
                     coaching: MockCoachRepository? = nil,
                     photos: MockPhotoStore? = nil,
                     autoReplies: Bool = false,
                     mockPicker: Bool = false,
                     deletedFixtures: Bool = false) -> GroupRepositories {
        let mocks = makeDataMocks(identity: identity,
                                  logger: logger,
                                  events: events,
                                  coaching: coaching,
                                  deletedFixtures: deletedFixtures)
        mocks.groups.photos = photos ?? MockPhotoStore()
        let (transport, attachments) = (MockRealtimeTransport(logger: logger), MockAttachmentStore())
        let unsent = unsentFiles(mockPicker: mockPicker, logger: logger)
        MockAttachmentURLProtocol.serve(attachments)
        return GroupRepositories(groups: mocks.groups,
                                 invites: mocks.invites,
                                 inbox: mocks.inbox,
                                 me: MockMeRepository(identity: identity, logger: logger),
                                 moderation: mocks.moderation,
                                 chat: MockChatRepository(groups: mocks.groups,
                                                          transport: transport,
                                                          identity: identity,
                                                          logger: logger,
                                                          attachments: attachments,
                                                          autoReplies: autoReplies,
                                                          deletedSender: deletedFixtures,
                                                          bookings: coaching),
                                 users: MockUserRepository(groups: mocks.groups,
                                                           events: events,
                                                           tournaments: mocks.tournaments,
                                                           profiles: profiles,
                                                           identity: identity,
                                                           logger: logger),
                                 groupChats: mocks.groupChats,
                                 tournaments: mocks.tournaments,
                                 tournamentInvites: mocks.tournamentInvites,
                                 eventInvites: mocks.eventInvites,
                                 realtimeTransport: transport,
                                 makeRealtimeEndpointProvider: { _ in
                                     FixedRealtimeEndpointProvider(url: AppConfig.Realtime.mockEndpoint)
                                 },
                                 attachmentUploader: MockAttachmentUploader(store: attachments),
                                 mediaPreparer: unsent.preparer,
                                 unsentDirectory: unsent.directory,
                                 attachmentSession: MockAttachmentURLProtocol.makeSession())
    }

    /// The mock world's unsent files: a folder of its own, so a mock run sweeps nothing of the device's and two
    /// mock worlds in one process nothing of each other's, and the preparer that writes into it.
    private static func unsentFiles(mockPicker: Bool,
                                    logger: any Logging) -> (directory: URL, preparer: any MediaPreparer) {
        let directory = UnsentFiles.mockDirectory()
        let preparer: any MediaPreparer = mockPicker
            ? MockMediaPreparer(directory: directory, logger: logger)
            : DeviceMediaPreparer(directory: directory, logger: logger)
        return (directory, preparer)
    }
}
#endif
