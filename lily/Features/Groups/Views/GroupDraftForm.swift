import SwiftUI

/// Every field of a group the edit sheet offers: name and description, the event type, where it plays (a public
/// group must say, a private one may) and what members may do. Who can join is fixed once created, so only the
/// wizard's visibility page ever offers it. Under each section the first thing still wrong with it.
struct GroupDraftForm: View {
    @Binding var draft: GroupDraft
    let issues: [GroupDraft.Issue]

    private typealias Copy = AppBranding.Groups.Create

    var body: some View {
        Form {
            groupSection
            whereSection
            permissionsSection
        }
        .scrollContentBackground(.hidden)
        .readableColumn()
        .tint(Color.lilyAccent)
    }

    private var groupSection: some View {
        Section {
            TextField(Copy.nameField, text: $draft.name, prompt: Text(Copy.namePlaceholder))
                .textInputAutocapitalization(.words)
                .accessibilityIdentifier(AccessibilityIdentifiers.createGroupName)
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                TextField(Copy.descriptionPlaceholder, text: $draft.description, axis: .vertical)
                    .textInputAutocapitalization(.sentences)
                    .lineLimit(DesignTokens.Layout.multilineFieldLines)
                    .accessibilityIdentifier(AccessibilityIdentifiers.createGroupDescription)
                OptionalMarker()
            }
            typeChoice
        } header: {
            Text(Copy.groupSection)
        } footer: {
            issues.first(of: .nameTooShort, .nameTooLong, .descriptionTooLong).map { Text(Copy.message(for: $0)) }
        }
    }

    /// One sport or any, folded as the event's edit form folds its type: the head of the list and the choice, a
    /// search, and "See all" for the rest. The picker draws its own caption, so the fold stays one row.
    private var typeChoice: some View {
        FoldedTypePicker(caption: Copy.eventType,
                         anyTitle: Copy.anyType,
                         selection: .oneOrAny(draft.type),
                         onSelect: { draft.type = $0 },
                         identifiers: .init(any: AccessibilityIdentifiers.createGroupTypeAny,
                                            type: AccessibilityIdentifiers.createGroupType(_:),
                                            search: AccessibilityIdentifiers.createGroupTypeSearch,
                                            fold: AccessibilityIdentifiers.createGroupTypeExpand))
    }

    /// The place the group plays at: Discover orders public groups by it and shows the distance to it.
    private var whereSection: some View {
        Section {
            PlaceFields(name: $draft.locationName,
                        coordinate: $draft.coordinate,
                        nameIdentifier: AccessibilityIdentifiers.createGroupLocationName,
                        pickerIdentifier: AccessibilityIdentifiers.createGroupPickOnMap,
                        detail: .init(text: $draft.locationDetail,
                                      identifier: AccessibilityIdentifiers.createGroupLocationDetail),
                        placeChosen: draft.placeChosen,
                        nameMarked: draft.visibility == .private)
        } header: {
            Text(AppBranding.Events.Create.whereSection)
        } footer: {
            if let issue = issues.first(of: .locationNameMissing, .locationNameTooLong, .coordinateMissing, .placeNotChosen) {
                Text(Copy.message(for: issue))
            } else {
                Text(draft.visibility == .public ? Copy.placePublicFooter : Copy.placePrivateFooter)
            }
        }
    }

    private var permissionsSection: some View {
        Section {
            GroupPermissionToggles(membersCanCreateEvents: $draft.membersCanCreateEvents,
                                   membersCanInvite: $draft.membersCanInvite)
        } header: {
            Text(Copy.permissionsSection)
        }
    }
}

#if DEBUG
#Preview {
    @Previewable @State var draft = GroupDraft()
    NavigationStack {
        ContentScreen {
            GroupDraftForm(draft: $draft, issues: draft.issues)
        }
    }
}
#endif
