import Foundation

/// A request made on the Coaches tab (a session's, a pack's): the page it is made on, and the one presentation
/// of its sheet above the tab's stack.
extension CoachDependencies {
    /// The hosts of the session request's sheet and of "Get a pack". Each yields with the shell's sheets to a
    /// screen shown under it.
    static func makeRequestSheets(over navigation: AppNavigation,
                                  logger: any Logging) -> (SessionRequestSheetHost, PackRequestSheetHost) {
        let session: SessionRequestSheetHost = makeRequestSheet(over: navigation, logger: logger)
        let pack: PackRequestSheetHost = makeRequestSheet(over: navigation, logger: logger)
        navigation.lowersRequestSheets = { [session, pack] in
            session.yield()
            pack.yield()
        }
        return (session, pack)
    }

    /// The host of a request's sheet. A request that went through leads on to My sessions, at the tab's
    /// root, which is asked to show the request's card: under the sheet, in one frame and with every sheet
    /// left standing, or with no sheet of the host's up, as any landing there. The navigation holds the
    /// hosts, not they it.
    private static func makeRequestSheet<Standing>(over navigation: AppNavigation,
                                                   logger: any Logging) -> RequestSheetHost<Standing> {
        RequestSheetHost(logger: logger,
                         leadsOnUnderSheet: { [weak navigation] request in
                             withoutAnimation { navigation?.landOnCoaches(.mySessions, for: request) }
                         },
                         leadsOn: { [weak navigation] request in navigation?.showCoaches(.mySessions, for: request) })
    }
}

extension AppDependencies {
    var requestSheet: SessionRequestSheetHost { coaches.requestSheet }
    var packSheet: PackRequestSheetHost { coaches.packSheet }

    /// The schedule page of a coach. Its request's sheet stands on the tab's host, which leads a request that
    /// went through on to My sessions.
    func makeCoachScheduleViewModel(for destination: CoachScheduleDestination) -> CoachScheduleViewModel {
        CoachScheduleViewModel(coach: destination.coach,
                               offerID: destination.offerID,
                               repository: coachRepository,
                               writer: bookingWriter,
                               bookings: myBookings,
                               packs: myPacks,
                               changes: coachChanges,
                               errorCenter: errorCenter,
                               messaging: makeSessionMessenger(),
                               logger: logger,
                               stay: { [stays] in stays.current },
                               sheet: requestSheet)
    }
}
