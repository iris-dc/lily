import SwiftUI

/// The inbox conversation: day chips and system cards anchored to the bottom like a chat, "Load earlier" above the
/// oldest item while a page before exists, and the empty state for a quiet inbox. The cards the store holds are
/// drawn at once; a first page still on its way leaves the screen bare, and what it brings (the cards, the empty or
/// the failed state) fades in. Opening it marks everything read, and so does an item that lands while it is open.
/// An invite card's menu raises the report sheet for its sender, or the centered confirmation of a block.
/// On a compact width the tab bar hides while it is open, as in a room; on a regular width it sits in the Chats
/// split view's detail under the tabs' top bar.
struct InboxView: View {
    @State private var viewModel: InboxViewModel

    /// The zero-height view after the cards, which the list rests on (`restsOnItsEnd(marker:)`).
    private static let endID = "inbox-end"

    private typealias Copy = AppBranding.Inbox

    init(viewModel: InboxViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        // Read once: every read builds the timeline again.
        let state = viewModel.listState
        return ContentScreen {
            list(in: state)
                .overlay { placeholder(for: state).arrivalFade(on: state) }
                // The newest cards stand at the list's end, on the bottom safe area.
                .standsOnTheWindow()
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .task { await viewModel.appear() }
        .onChange(of: viewModel.newestID) { Task { await viewModel.noteNewItems() } }
        .sheet(item: $viewModel.reporting) { target in
            if let report = viewModel.reportViewModel(for: target) {
                ReportSheet(viewModel: report, errorCenter: viewModel.errorCenter)
            }
        }
        .alert(item: $viewModel.blocking,
               title: { AppBranding.Moderation.blockConfirmationTitle(name: $0.name) },
               actions: { sender in
                   Button(AppBranding.Moderation.block, role: .destructive) { Task { await viewModel.block(sender) } }
                   Button(AppBranding.Forms.cancel, role: .cancel) {}
               },
               message: { _ in Text(AppBranding.Moderation.blockConfirmationMessage) })
    }

    private func list(in state: ListState) -> some View {
        ScrollView {
            // No spacing, so the end marker is the content's end.
            VStack(spacing: 0) {
                // Not lazy: a lazy stack anchored at its end places the viewport by the heights it guesses, and
                // where every card is taller than the screen (the largest type sizes) the guess is an empty
                // stretch. The inbox is a page of cards at a time, each a few lines of text.
                VStack(spacing: DesignTokens.Spacing.md) {
                    loadEarlierSlot
                    ForEach(viewModel.rows) { row in
                        view(for: row)
                    }
                }
                // Inside the scroll view, which keeps its place on the end: only the cards come and go.
                .arrivalFade(on: state)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .padding(.vertical, DesignTokens.Spacing.md)
                .readableColumn()
                Color.clear
                    .frame(height: 0)
                    .id(Self.endID)
            }
        }
        .restsOnItsEnd(marker: Self.endID)
        .refreshable { await viewModel.refresh() }
    }

    @ViewBuilder private func view(for row: InboxTimelineRow) -> some View {
        switch row {
        case .day(let day):
            DaySeparator(day: day, now: viewModel.now())
        case .item(let item):
            InboxItemRow(item: item, viewModel: viewModel)
        }
    }

    /// A button rather than a scroll trigger: the inbox is short, and a tap never fights the bottom anchor.
    @ViewBuilder private var loadEarlierSlot: some View {
        if viewModel.hasOlder {
            Button(Copy.loadEarlier) { Task { await viewModel.loadOlder() } }
                .lilyGlassButton(sizing: .fitted, labelColor: .lilyInk)
                .disabled(viewModel.isLoadingOlder)
        }
    }

    /// Nothing to see while the first page loads; the empty or failed state for an inbox with nothing to show.
    @ViewBuilder private func placeholder(for state: ListState) -> some View {
        switch state {
        case .content:
            EmptyView()
        case .loading:
            LoadingSpace()
        case .failed:
            EmptyStateView.loadFailed(title: Copy.loadFailedTitle,
                                      message: AppBranding.Events.loadFailedMessage)
        case .empty:
            EmptyStateView(symbolName: DesignTokens.Symbols.inbox, title: Copy.emptyTitle, message: Copy.emptyMessage)
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        InboxView(viewModel: dependencies.makeInboxViewModel())
    }
}
#endif
