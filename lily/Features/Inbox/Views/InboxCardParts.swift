import SwiftUI

/// The pieces every inbox card is built from, so the group and tournament invites and the game and match reminders
/// share one look: the card itself, the bold invitation sentence, the Accept / Decline row and the tappable card with
/// a chevron.
extension View {
    /// The card of an inbox item: the surface colour in the bubble radius, full width, ink text like a bubble's (a
    /// plain fill, never glass: the list draws many at once).
    func inboxCard() -> some View {
        padding(DesignTokens.Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(Color.lilyInk)
            .background(Color.lilySurface, in: .rect(cornerRadius: DesignTokens.Radius.bubble))
    }
}

/// "**Noor** invited you to **Climbing Buddies**": the names in bold, the words around them from the copy, so the bold
/// runs land wherever a language puts them.
struct InviteSentence: View {
    let inviter: String
    let target: String

    /// Stand-ins formatted into the copy in place of the names.
    private static let inviterMarker = "\u{FFFC}1"
    private static let targetMarker = "\u{FFFC}2"

    var body: Text {
        var text = AttributedString(AppBranding.Inbox.invitedYou(inviter: Self.inviterMarker, group: Self.targetMarker))
        SentenceEmphasis.replace(Self.inviterMarker, with: inviter, in: &text)
        SentenceEmphasis.replace(Self.targetMarker, with: target, in: &text)
        return Text(text)
    }
}

/// "**Sunset 5-a-side** was cancelled": one name in bold inside the localized copy, wherever a language puts it.
struct NoticeSentence: View {
    let name: String
    /// The copy, given the stand-in the name replaces.
    let copy: (String) -> String

    private static let marker = "\u{FFFC}1"

    var body: Text {
        var text = AttributedString(copy(Self.marker))
        SentenceEmphasis.replace(Self.marker, with: name, in: &text)
        return Text(text)
    }
}

/// Swaps a formatting marker for a strongly emphasised run, so the sentences' bold names land wherever a language
/// puts them.
enum SentenceEmphasis {
    static func replace(_ marker: String, with name: String, in text: inout AttributedString) {
        guard let range = text.range(of: marker) else { return }
        var emphasised = AttributedString(name)
        emphasised.inlinePresentationIntent = .stronglyEmphasized
        text.replaceSubrange(range, with: emphasised)
    }
}

/// An invite's card: the mark, the sentence, a detail line, then Accept / Decline while it is open and its status once
/// it is not. A container first: an identifier on a bare stack is stamped on every element inside it, the buttons
/// included.
struct InboxInviteCard<Mark: View, Details: View>: View {
    let item: InboxItem
    let viewModel: InboxViewModel
    let inviter: String
    let target: String
    /// What an answered or lapsed invite says in place of its buttons; `nil` while it is still open.
    let status: String?
    @ViewBuilder let mark: () -> Mark
    @ViewBuilder let details: () -> Details

    /// A long press offers Report and Block for the sender; the menu is attached only where it offers
    /// something, since an empty one would still lift the card. The card lifts in its own corners.
    var body: some View {
        if let sender = item.inviteSender, viewModel.canModerate(sender) {
            card
                .contentShape(.contextMenuPreview, .rect(cornerRadius: DesignTokens.Radius.bubble))
                .contextMenu { InviteSenderMenu(sender: sender, viewModel: viewModel) }
        } else {
            card
        }
    }

    private var card: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
            mark()
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                InviteSentence(inviter: inviter, target: target).font(.body)
                details()
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                if let status {
                    Text(status)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                } else {
                    InboxInviteActions(item: item, viewModel: viewModel)
                }
            }
        }
        .inboxCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.inboxItem(item.id))
    }
}

/// What a long press on an invite's card offers about its sender: a report of the person, and a block, which the
/// screen confirms before it is made. The items are the ones a chat bubble's menu has for its sender.
struct InviteSenderMenu: View {
    let sender: InviteSender
    let viewModel: InboxViewModel

    var body: some View {
        Button(AppBranding.Moderation.reportPerson, systemImage: DesignTokens.Symbols.report) {
            viewModel.askToReport(sender)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.inboxReportSender)
        if viewModel.canBlock(sender) {
            Button(AppBranding.Moderation.block, systemImage: DesignTokens.Symbols.block, role: .destructive) {
                viewModel.askToBlock(sender)
            }
            .accessibilityIdentifier(AccessibilityIdentifiers.inboxBlockSender)
        }
    }
}

/// Accept and Decline under an open invite: a card's own buttons, the accent capsule and the quiet one, which
/// keep their look while an answer is out; side by side while both fit on one line there, else under each other.
/// Never the system's glass capsules: where another card's lifted menu stands over them, those take the first
/// tap meant for the menu's item above them.
struct InboxInviteActions: View {
    let item: InboxItem
    let viewModel: InboxViewModel

    private typealias Copy = AppBranding.Inbox

    var body: some View {
        CardButtonsRow {
            Button(Copy.accept) { Task { await viewModel.accept(item) } }
                .lilyCardButton(.primary)
                .accessibilityIdentifier(AccessibilityIdentifiers.inboxAccept(item.id))
            Button(Copy.decline) { Task { await viewModel.decline(item) } }
                .lilyCardButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.inboxDecline(item.id))
        }
        .padding(.top, DesignTokens.Spacing.xs)
    }
}

/// A card that opens something on a tap (a reminder's game or tournament): the glyph, the details and a chevron whose
/// accessibility label names the destination.
struct InboxOpenCard<Details: View>: View {
    let item: InboxItem
    let isBusy: Bool
    let symbol: String
    let openLabel: String
    @ViewBuilder let details: () -> Details
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
                AvatarCircle(systemImage: symbol, size: DesignTokens.Layout.avatarMedium)
                details()
                    .multilineTextAlignment(.leading)
                Spacer(minLength: DesignTokens.Spacing.sm)
                Image(systemName: DesignTokens.Symbols.chevron)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(openLabel)
            }
            .inboxCard()
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .disabled(isBusy)
        .accessibilityIdentifier(AccessibilityIdentifiers.inboxItem(item.id))
    }
}
