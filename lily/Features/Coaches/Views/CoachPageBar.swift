import SwiftUI

/// The pinned bar of a coach's page: the chat as a quiet circle beside "Book a session"; where no booking is
/// offered (a coach who paused) the chat takes the primary slot, and nothing mounts on the caller's own page. A
/// guest tapping either is handed back to the page, which asks them to sign in. The bar fades on what it draws:
/// in as the sections do for a coach the page had to wait for, since nothing can be offered before, and from one
/// offer to another when the coach as read offers something else than the copy the page opened on.
struct CoachPageBar: View {
    let viewModel: CoachPageViewModel
    /// A guest asked for what only a signed-in caller gets; the words name it in the page's log line.
    let onGuestAsk: (String) -> Void

    private typealias Copy = AppBranding.Coaches.Page

    var body: some View {
        buttons
            .animation(.arrival, value: [viewModel.chat, viewModel.booking])
    }

    @ViewBuilder private var buttons: some View {
        let primary = DetailBarPrimary(offersAction: viewModel.booking != .none,
                                       canOpenChat: viewModel.chat != .none,
                                       canInvite: false)
        if primary != .none {
            DetailActionBar {
                if viewModel.chat != .none, primary != .chat {
                    AsyncButton(action: openChat, label: { Image(systemName: DesignTokens.Symbols.chat) })
                        .lilyGlassIconButton()
                        .accessibilityLabel(AppBranding.People.message)
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachActionChat)
                }
            } primary: {
                if primary == .chat {
                    AsyncButton(action: openChat, label: {
                        DetailBarPrimaryLabel(title: AppBranding.People.message, systemImage: DesignTokens.Symbols.chat)
                    })
                    .lilyProminentButton()
                    .accessibilityLabel(AppBranding.People.message)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachActionChat)
                } else {
                    bookButton
                }
            }
        }
    }

    /// A signed-in caller is taken to the coach's schedule, pushed on whatever stack the page is on; a guest signs
    /// in first.
    @ViewBuilder private var bookButton: some View {
        if viewModel.booking == .open, let coach = viewModel.coach {
            NavigationLink(value: CoachScheduleDestination(coach: coach)) { bookLabel }
                .lilyProminentButton()
                .accessibilityLabel(Copy.bookSession)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachActionBook)
        } else {
            Button {
                onGuestAsk("book a session")
            } label: {
                bookLabel
            }
            .lilyProminentButton()
            .accessibilityLabel(Copy.bookSession)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachActionBook)
        }
    }

    /// The title while it fits on one line, the glyph alone otherwise (the largest type sizes), so the capsule
    /// never wraps over the page; the button carries the title for VoiceOver either way.
    private var bookLabel: some View {
        ViewThatFits(in: .horizontal) {
            Text(Copy.bookSession)
                .lineLimit(1)
            Image(systemName: DesignTokens.Symbols.addEvent)
        }
    }

    private func openChat() async {
        if viewModel.chat == .signIn {
            onGuestAsk("message the coach")
        } else {
            await viewModel.message()
        }
    }
}
