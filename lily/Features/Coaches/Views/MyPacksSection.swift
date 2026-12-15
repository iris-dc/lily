import SwiftUI

/// "My packs" on My sessions, after what is to answer and the next session: the caller's approved packs, then
/// the requests that wait for a coach, each a card of its own by the pack's id, so one that is closed or taken
/// back fades out of the list. Closing a pack and taking a request back ask first, in one centred question that
/// says what a yes means; the question is the pane's to host (`packQuestion(of:)`), since this section is no
/// view at all without a pack to list.
struct MyPacksSection: View {
    let viewModel: MyPacksViewModel

    var body: some View {
        let listings = viewModel.listings
        if !listings.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                SectionTitle(text: AppBranding.Coaches.PlayerPacks.sectionTitle)
                ForEach(listings) { listing in
                    MyPackCard(listing: listing, viewModel: viewModel)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                        .transition(.opacity)
                }
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.myPacks)
        }
    }
}

extension View {
    /// Hosts the question "My packs" asks before it closes a pack or takes a request back. On a view that
    /// stays whatever the packs do: a host that left with the section's last card would leave the question
    /// standing, for the next pack that arrives to raise.
    func packQuestion(of viewModel: MyPacksViewModel) -> some View {
        @Bindable var viewModel = viewModel
        return alert(item: $viewModel.question,
                     title: { $0.title },
                     actions: { question in
                         Button(question.confirmTitle, role: .destructive) {
                             Task { await viewModel.confirm(question) }
                         }
                         Button(question.keepTitle, role: .cancel) {}
                     },
                     message: { Text($0.message) })
    }
}

/// One pack under "My packs": the coach's initials beside their name, the offer the pack is of, and what it
/// holds. An approved pack says what it has left beside a small meter and leads on to the booking of its next
/// session while one is left, the card's call to action, with a quiet Close beside it; a request is the quieter
/// card, whose mark says whose answer it waits for, with its withdrawal. A pack has no page: the card itself
/// opens nothing, only its buttons act. The last row starts at the card's own edge, under the initials, where
/// the session cards beside it start their marks and buttons.
struct MyPackCard: View {
    let listing: MyPackListing
    let viewModel: MyPacksViewModel

    private typealias Copy = AppBranding.Coaches.PlayerPacks

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                InitialsBeside(name: listing.coachName) { lines }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(AccessibilityIdentifiers.myPackLines(listing.id))
                actions
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.myPack(listing.id))
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(listing.coachName)
                .font(LilyTheme.Fonts.itemTitle)
            PackFactLines(offerLine: listing.offerLine, countLine: listing.countLine, leftShare: listing.leftShare)
        }
        .multilineTextAlignment(.leading)
    }

    /// The card's last row. A request: whose answer it waits for, and its withdrawal. An approved pack: the
    /// booking of its next session, which a pack with none left does not offer, and its Close.
    @ViewBuilder private var actions: some View {
        if let waiting = listing.waitingLine {
            SessionActionRow {
                SessionMark(standing: .waiting(waiting))
            } action: {
                if listing.offersWithdraw {
                    quiet(Copy.withdraw, AccessibilityIdentifiers.myPackWithdraw(listing.id)) {
                        viewModel.askToWithdraw(listing.pack)
                    }
                }
            }
        } else {
            SessionActionRow {
                if listing.offersBooking { book }
            } action: {
                if listing.offersClose {
                    quiet(Copy.closePack, AccessibilityIdentifiers.myPackClose(listing.id)) {
                        viewModel.askToClose(listing.pack)
                    }
                }
            }
        }
    }

    /// The button stays as it is while the pack's coach is read; the view model drops a second tap.
    private var book: some View {
        AsyncButton(action: { await viewModel.book(listing.pack) }, label: {
            Label(AppBranding.Coaches.Page.bookSession, systemImage: DesignTokens.Symbols.addEvent)
        })
        .lilyCardButton(.primary)
        .accessibilityIdentifier(AccessibilityIdentifiers.myPackBook(listing.id))
    }

    private func quiet(_ title: String, _ identifier: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .lilyCardButton()
            .accessibilityIdentifier(identifier)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let packs = dependencies.makeMyPacksViewModel()
    ContentScreen {
        ScrollView {
            MyPacksSection(viewModel: packs)
        }
    }
    .packQuestion(of: packs)
    .task { await dependencies.myPacks.reload(as: .booker) }
}
