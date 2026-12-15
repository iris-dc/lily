import SwiftUI

/// The sheet a coach approves a request on: who asks for what and when, the invitation that goes with the
/// approval (one generated line, then the coach's usual text) in a field of its own, the line that the
/// confirmation in the chat says the rest, and the two approvals. Once what the coach wrote is worth keeping, a
/// switch offers to keep it as their usual text, or to remove the stored one they left nothing of. The screen
/// that raised the sheet closes it when the request is answered; a refusal shows in the popup mounted here.
struct ApproveInviteSheet: View {
    @State private var viewModel: ApproveInviteViewModel
    private let errorCenter: ErrorCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.motion) private var motion

    private typealias Copy = AppBranding.Coaches.ApproveInvite

    init(viewModel: ApproveInviteViewModel, errorCenter: ErrorCenter) {
        _viewModel = State(initialValue: viewModel)
        self.errorCenter = errorCenter
    }

    private var booking: Booking { viewModel.booking }
    private var fieldTitle: String { Copy.fieldTitle(booking.bookerFirstName) }

    var body: some View {
        NavigationStack {
            ContentScreen {
                ScrollView {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                        summary
                        invitation
                        if viewModel.invitation.offersSavingUsual { saveUsual }
                        approvals
                    }
                    .padding(DesignTokens.Layout.screenMargin)
                    .readableColumn()
                    // The switch comes and goes with what is typed; the buttons under it make room.
                    .animation(motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.fast) : nil,
                               value: viewModel.invitation.offersSavingUsual)
                }
                .scrollBounceBehavior(.basedOnSize)
                // The approvals stand under the field: any scroll towards them lowers the keyboard.
                .scrollDismissesKeyboard(.immediately)
            }
            .navigationTitle(Copy.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppBranding.Forms.cancel, role: .cancel) { dismiss() }
                        .lilyToolbarTextButton()
                        .disabled(viewModel.isApproving)
                }
            }
            .tint(Color.lilyAccent)
        }
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isApproving)
    }

    private var summary: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Label(booking.shownBookerName, systemImage: DesignTokens.Symbols.profile)
                Label(viewModel.offerLine, systemImage: DesignTokens.Symbols.coachOffers)
                if let pack = viewModel.packLine {
                    Label(pack, systemImage: DesignTokens.Symbols.playerPack)
                }
                Label(viewModel.format.session(from: booking.startsAt, to: booking.endsAt),
                      systemImage: DesignTokens.Symbols.time)
            }
            .labelStyle(.iconColumn)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.approveInviteSummary)
    }

    /// The field's name stands over it, since the field opens filled in and a placeholder would never show.
    private var invitation: some View {
        @Bindable var viewModel = viewModel
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text(fieldTitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, DesignTokens.Spacing.xs)
                .accessibilityHidden(true)
            TextField("", text: $viewModel.invitation.text, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(DesignTokens.Layout.approveInviteLines)
                .lilyMultilineField()
                .accessibilityLabel(fieldTitle)
                .accessibilityIdentifier(AccessibilityIdentifiers.approveInviteText)
            if viewModel.invitation.isTooLong {
                ValidationHint(AppBranding.Forms.tooLong(limit: AppConfig.Coaches.invitationLimit))
                    .font(.footnote)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
            }
            Text(Copy.confirmationNote(hasVenue: booking.venue != nil))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, DesignTokens.Spacing.xs)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// One switch: it keeps what the coach wrote as their usual text, or removes the stored one where they
    /// left nothing of it, and says which.
    private var saveUsual: some View {
        @Bindable var viewModel = viewModel
        return GlassCard {
            Toggle(viewModel.invitation.removesUsual ? Copy.removeUsual : Copy.saveUsual, isOn: $viewModel.savesUsualText)
                .accessibilityIdentifier(AccessibilityIdentifiers.approveInviteSaveUsual)
        }
        .transition(.opacity)
    }

    /// The buttons stay as they are while the approval is out; the view model drops a second tap.
    private var approvals: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            AsyncButton(Copy.send, action: sendAction)
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.approveInviteSend)
            AsyncButton(Copy.withoutMessage) { await viewModel.approveWithoutMessage() }
                .lilyTextButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.approveInviteWithoutMessage)
        }
    }

    /// `nil` keeps the button off while there is no text to send, or more than the limit.
    private var sendAction: (() async -> Void)? {
        guard viewModel.invitation.canSend else { return nil }
        return { await viewModel.send() }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: true)
    Color.clear.sheet(isPresented: .constant(true)) {
        if let own = coaches[MockCoachFixtures.callerMarker], let offer = own.offers.first {
            let booking = Booking(id: MockCoachFixtures.piotrRequestID,
                                  coach: own,
                                  bookerId: MockCoachFixtures.personID("Piotr"),
                                  bookerName: "Piotr",
                                  offer: offer,
                                  startsAt: Date.now + .day,
                                  createdAt: .now)
            ApproveInviteSheet(viewModel: dependencies.makeApproveInviteViewModel(for: booking) { _ in true },
                               errorCenter: dependencies.errorCenter)
        }
    }
}
