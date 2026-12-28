import Foundation

nonisolated extension AppBranding {
    /// Copy of the groups screens, the group detail, the group form and the invite sheet.
    enum Groups {
        static var title: String { localized("Groups") }
        static var discover: String { localized("Discover") }
        static var discoverTitle: String { localized("Discover groups") }
        static var seeAll: String { localized("See all") }
        /// Folds what "See all" expanded, and Activity's grown sections.
        static var showLess: String { localized("Show less") }
        static var publicVisibility: String { localized("Public") }
        static var privateVisibility: String { localized("Private") }
        static var publicFooter: String { localized("Anyone can find and join") }
        static var privateFooter: String { localized("Only people who are invited can join") }
        static var openChat: String { localized("Open chat") }
        static var invite: String { localized("Invite") }
        static var createGame: String { AppBranding.Events.Create.submit }
        static var joinGroup: String { localized("Join group") }
        static var groupFull: String { localized("Group is full") }
        static var inviteOnly: String { localized("Invite only") }
        static var unavailable: String { localized("This group is no longer available") }
        static var discoverEmptyTitle: String { localized("Nothing found") }
        static var discoverEmptyMessage: String { localized("Try another name or event type.") }
        static var discoverLookFurther: String { localized("Keep looking") }
        static var eventsEmptyTitle: String { AppBranding.Home.noEventsTitle }
        static var eventsSection: String { AppBranding.Events.eventsSection }
        static var membersSection: String { localized("Members") }
        static var bannedSection: String { localized("Banned") }
        static var youSuffix: String { localized("You") }
        static var joinedCaption: String { localized("Joined") }
        static var activeTodayCaption: String { localized("Active today") }
        /// Under "Hosted in" for a private group's game: the link is withheld, the name stays.
        static var membersOnly: String { localized("Members only") }
        static var unread: String { localized("Unread messages") }
        static var eventsEmptyMessage: String { localized("Events created in this group show up here.") }
        static var unavailableMessage: String { localized("It may have been deleted, or it is private.") }
        static var loadFailedTitle: String { localized("Couldn't load group") }
        static var loadFailedMessage: String { localized("Check your connection and try again.") }
        static var tryAgain: String { localized("Try again") }
        /// Roles as members see them.
        static var ownerRole: String { localized("Owner") }
        static var adminRole: String { localized("Admin") }
        static var memberRole: String { localized("Member") }
        /// Toolbar menu and member actions, with the confirmations the destructive ones ask for.
        static var edit: String { AppBranding.Events.Edit.action }
        static var leave: String { localized("Leave group") }
        static var delete: String { localized("Delete group") }
        static var reportGroup: String { localized("Report group") }
        static var makeAdmin: String { localized("Make admin") }
        static var removeAdmin: String { localized("Remove admin") }
        static var removeMember: String { AppBranding.remove }
        static var banMember: String { localized("Ban") }
        static var unbanMember: String { localized("Unban") }

        static func members(_ count: Int) -> String {
            localized("\(count) members")
        }

        static func hostedIn(groupName: String) -> String {
            localized("Hosted in \(groupName)")
        }

        /// The confirmations the destructive toolbar and member actions ask for.
        static func leaveConfirmation(groupName: String) -> String {
            localized("Leave \(groupName)?")
        }

        static func deleteConfirmation(groupName: String) -> String {
            localized("Delete \(groupName)? Its chat is deleted too.")
        }

        static func removeConfirmation(memberName: String) -> String {
            localized("Remove \(memberName) from the group?")
        }

        static func banConfirmation(memberName: String) -> String {
            localized("Ban \(memberName)? They cannot rejoin.")
        }

        /// Caption parts joined with the dot every card uses ("34 members · Football · Active today").
        static func caption(_ parts: [String]) -> String {
            parts.joined(separator: AppBranding.Events.captionSeparator)
        }

        /// A group's caption from its count and type, with `suffix` appended when given ("Active today" on a row,
        /// "Joined" on a tile); `SportGroup` and `GroupSummary` both format through here.
        static func groupCaption(memberCount: Int, type: EventType?, suffix: String? = nil) -> String {
            var parts = [members(memberCount)]
            if let type { parts.append(type.displayName) }
            if let suffix { parts.append(suffix) }
            return caption(parts)
        }

        enum Create {
            /// The "+" menu's group item; the edit sheet titles with `editTitle`.
            static var title: String { localized("New group") }
            static var editTitle: String { localized("Edit group") }
            static var submit: String { localized("Create group") }
            static var save: String { AppBranding.Events.Edit.save }
            static var groupSection: String { AppBranding.Events.Create.group }
            static var permissionsSection: String { localized("Members may") }
            static var membersCanCreateEvents: String { localized("Create events") }
            static var membersCanInvite: String { Groups.Invite.title }
            static var anyType: String { AppBranding.Events.Filter.anyType }
            static var nameField: String { localized("Name") }
            static var namePlaceholder: String { localized("Kreuzberg Kickers") }
            static var descriptionPlaceholder: String { localized("What the group is about") }
            static var eventType: String { AppBranding.Events.Filter.eventType }
            static var visibility: String { localized("Who can join") }
            /// The mock repository has no profile to read the owner's name from; the backend stamps the real one.
            static var mockOwnerName: String { Groups.youSuffix }
            /// Under the place fields while nothing is wrong with them: why a public group names one, and that a
            /// private one need not.
            static var placePublicFooter: String { localized("People nearby find the group by where it plays.") }
            static var placePrivateFooter: String { localized("Optional for a private group.") }

            /// The line under a field for one issue, naming the limit from `AppConfig.Groups`.
            static func message(for issue: GroupDraft.Issue) -> String {
                let limits = AppConfig.Groups.self
                return switch issue {
                case .nameTooShort: localized("Give the group a name of at least \(limits.nameLength.lowerBound) characters")
                case .nameTooLong: Forms.nameTooLong(limit: limits.nameLength.upperBound)
                case .descriptionTooLong: Forms.descriptionTooLong(limit: limits.descriptionMaxLength)
                case .locationNameMissing: localized("Name the place where the group plays")
                case .locationNameTooLong: Forms.placeNameTooLong(limit: limits.locationNameMaxLength)
                case .coordinateMissing: AppBranding.Events.Create.pickOnMap
                case .placeNotChosen: AppBranding.Events.Create.placeNotChosen
                }
            }
        }

        /// The sheet that invites people the caller shares a group or a game with; the invitee answers from their inbox.
        enum Invite {
            static var title: String { localized("Invite people") }
            static var done: String { AppBranding.done }
            static var searchPrompt: String { localized("Search people") }
            /// The row's button before and after the invite went out.
            static var send: String { Groups.invite }
            static var sent: String { localized("Invited") }
            static var emptyTitle: String { localized("Nobody to invite yet") }
            static var emptyMessage: String { localized("People you share a group or an event with show up here.") }
            static var noMatchesTitle: String { localized("Nobody found") }
            static var noMatchesMessage: String { localized("Try another name.") }
            static var loadFailedTitle: String { localized("Couldn't load people") }

            /// Where the caller knows the person from: the shared group's name, the shared game's title, or the
            /// tournament they played in until its organiser took them out.
            static func viaGroup(_ name: String) -> String {
                localized("In \(name)")
            }

            static func viaEvent(_ title: String) -> String {
                localized("Played \(title)")
            }

            static func viaTournament(_ name: String) -> String {
                localized("Played in \(name)")
            }
        }
    }
}

nonisolated extension AppBranding.Events.Create {
    /// The Group row of the event form: the picker's label, and its choice for a game of the host's own.
    static var group: String { localized("Group") }
    static var noGroup: String { localized("No group") }
    /// Footer under a read-only "No group" row: the caller is in groups, but none lets them host.
    static var noEligibleGroups: String { localized("Your groups let only their admins host events.") }
}
