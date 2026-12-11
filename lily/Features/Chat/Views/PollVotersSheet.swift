import SwiftUI

/// Who voted for what in a public poll: a section per option, its count at the trailing edge, with its voters in the
/// order they voted, each behind their initials. One list from the first frame: the options, their counts and a row
/// for every vote the message counts stand at once, the rows blank, and the voters fade in on those rows when they
/// load. Nothing is rebuilt, so the list keeps its offset and VoiceOver its focus, and nothing moves unless the answer
/// counts differently from the message; VoiceOver hears the wait meanwhile (`LoadingSpace`). A failed load closes the
/// sheet and reaches the popup under it.
struct PollVotersSheet: View {
    let message: ChatMessage
    let viewModel: ChatViewModel
    let errorCenter: ErrorCenter
    @State private var voters: PollVoters?
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Chat.Polls

    var body: some View {
        NavigationStack {
            ContentScreen {
                List {
                    ForEach(message.poll?.options ?? []) { option in
                        // One answer for the header and the rows, so the count never disagrees with them.
                        let slots = option.voterSlots(in: voters)
                        Section {
                            rows(slots)
                        } header: {
                            HStack {
                                Text(verbatim: option.text)
                                Spacer()
                                Text(slots.count, format: .number)
                                    .monospacedDigit()
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .readableColumn()
                .overlay {
                    if voters == nil { LoadingSpace() }
                }
            }
            .navigationTitle(Copy.votes)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppBranding.done) { dismiss() }
                        .lilyToolbarTextButton()
                }
            }
            .tint(Color.lilyAccent)
        }
        .lilyFormSheet()
        .errorPopup(errorCenter)
        .task { await load() }
    }

    /// A row per slot; "Nobody yet" where no vote is counted.
    @ViewBuilder private func rows(_ slots: [PollVoters.Voter?]) -> some View {
        if slots.isEmpty {
            Text(Copy.nobodyYet).foregroundStyle(.secondary)
        } else {
            // By position: a voter lands on the row that stood for their vote.
            ForEach(slots.indices, id: \.self) { index in
                row(slots[index])
            }
        }
    }

    /// A voter behind their initials; one not known yet holds the row unseen and fades in where it stands.
    private func row(_ voter: PollVoters.Voter?) -> some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            AvatarCircle(initials: voter?.name.initials ?? "", size: DesignTokens.Layout.avatarSmall, tint: .secondary)
                .accessibilityHidden(true)
            Text(verbatim: voter?.name ?? AppBranding.lineHolder)
        }
        .opacity(voter == nil ? 0 : 1)
        .animation(.arrival, value: voter == nil)
        .accessibilityHidden(voter == nil)
    }

    private func load() async {
        guard let loaded = await viewModel.voters(of: message) else {
            dismiss()
            return
        }
        voters = loaded
    }
}
