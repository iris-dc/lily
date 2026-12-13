import SwiftUI

/// The request for the chosen session, over the grid at half height: what is asked for (the coach and the offer, the
/// day and time, the place, the price), an optional note, and the one button, with a line that the coach approves
/// each request. Where the caller holds a pack of the offer with a session left, the session is taken from it:
/// "From your pack · 2 left" stands in the price's place, over a switch that pays for this one instead. While
/// the caller's packs are still being read, neither is known: the price's place is the space the line is awaited
/// in, the button is off, and what the read answers fades in. The switch is off while the request is out. The
/// schedule's view model sends it; a refusal shows in the popup mounted here. Once the request went through, the
/// sheet turns into "Request sent" (`RequestSentPage`) in one fade and takes its whole height; Done there, or a
/// swipe down, closes it, and the view model leads on.
/// On a regular width it is a form sheet at its whole height: half of that one cut the line under the button.
struct CoachRequestSheet: View {
    @Bindable var viewModel: CoachScheduleViewModel
    /// The request as the sheet was opened for it: its start and offer do not change while it is up.
    let request: BookingRequest
    let format: SessionTimeFormat
    let errorCenter: ErrorCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.layoutMode) private var layoutMode
    /// The sheet has offered the choice between a pack and the price: it holds a card more than half its
    /// height has room for, and keeps its whole height whatever becomes of the pack while it is up.
    @State private var hasOfferedPack: Bool

    private typealias Copy = AppBranding.Coaches.Request

    /// A sheet that opens with the choice of a pack opens at its whole height, not at half and then up.
    init(viewModel: CoachScheduleViewModel, request: BookingRequest, format: SessionTimeFormat, errorCenter: ErrorCenter) {
        _viewModel = Bindable(wrappedValue: viewModel)
        self.request = request
        self.format = format
        self.errorCenter = errorCenter
        _hasOfferedPack = State(initialValue: viewModel.offersPackChoice)
    }

    private var coach: Coach { viewModel.coach }
    private var offer: CoachOffer? { coach.offer(id: request.offerID) }
    private var isSent: Bool { viewModel.sent != nil }

    var body: some View {
        NavigationStack {
            ContentScreen {
                page
                    .arrivalFade(on: isSent)
            }
            // "Request sent" carries its own title; the bar stays, so nothing moves under the fade.
            .navigationTitle(isSent ? "" : Copy.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isSent {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(AppBranding.Forms.cancel, role: .cancel) { dismiss() }
                            .lilyToolbarTextButton()
                            .disabled(viewModel.isRequesting)
                    }
                }
            }
            .tint(Color.lilyAccent)
        }
        .presentationDetents(detents)
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isRequesting || viewModel.isSayingHello)
        .onChange(of: viewModel.offersPackChoice) { _, offered in
            if offered { hasOfferedPack = true }
        }
    }

    /// Half is room enough for the request's summary and its button; the accessibility type sizes need the whole
    /// sheet, and so do a regular width's form sheet, which is shorter than a phone's, and a request with the
    /// choice of a pack. "Request sent" takes the whole sheet on every width: it holds more, and a field the
    /// keyboard must leave in sight.
    private var detents: Set<PresentationDetent> {
        isSent || typeSize.isAccessibilitySize || layoutMode.isRegular || hasOfferedPack ? [.large] : [.medium, .large]
    }

    @ViewBuilder private var page: some View {
        if let sent = viewModel.sent {
            RequestSentPage(model: sent, format: format) { viewModel.finishRequest() }
        } else {
            form
        }
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                summary
                packChoice
                note
                submit
            }
            .padding(DesignTokens.Layout.screenMargin)
            .readableColumn()
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
    }

    private var summary: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Label(AppBranding.Groups.caption([coach.shownName] + (offer.map { [$0.name] } ?? [])),
                      systemImage: DesignTokens.Symbols.profile)
                Label(format.session(from: request.startsAt, to: end), systemImage: DesignTokens.Symbols.time)
                Label(coach.locationName, systemImage: DesignTokens.Symbols.location)
                payment
                    .arrivalFade(on: awaitsPayment)
            }
            .labelStyle(.iconColumn)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachRequestSummary)
    }

    /// Nothing is known yet of what the session is paid from: the caller's packs are being read and the last
    /// answer held no pack of the offer. A pack already known stays on the sheet while it is read again.
    private var awaitsPayment: Bool { viewModel.awaitsPacks && viewModel.requestPack == nil }

    /// In the price's place: the pack the session is taken from with what it has left, else the price; the
    /// space either is awaited in while the caller's packs are still being read.
    @ViewBuilder private var payment: some View {
        if let pack = viewModel.requestPack {
            Label(AppBranding.Coaches.PlayerPacks.fromYourPack(left: pack.remaining),
                  systemImage: DesignTokens.Symbols.playerPack)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachRequestPack)
        } else if awaitsPayment {
            LoadingSpace()
        } else if let offer {
            Label(offer.isFree ? offer.priceText : Copy.paidOnTheSpot(offer.priceText),
                  systemImage: DesignTokens.Symbols.price)
        }
    }

    /// The switch from the pack to the price and back, only while there is a pack to take the session from. A
    /// request that is out goes as it was sent: the switch waits for its answer.
    @ViewBuilder private var packChoice: some View {
        if viewModel.offersPackChoice {
            GlassCard {
                Toggle(AppBranding.Coaches.PlayerPacks.paySingly, isOn: $viewModel.paysSingly)
                    .disabled(viewModel.isRequesting)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachRequestPaySingly)
            }
        }
    }

    /// `nil` keeps the button off while the note is over its limit, and while the caller's packs are being
    /// read: what the request is paid from is not settled until they answer.
    private var submitAction: (() async -> Void)? {
        guard !viewModel.isNoteTooLong, !viewModel.awaitsPacks else { return nil }
        return { await viewModel.submitRequest() }
    }

    private var end: Date {
        request.startsAt.addingTimeInterval(TimeInterval(offer?.minutes ?? 0) * .minute)
    }

    /// The field says what it is for in its placeholder; at the accessibility type sizes a placeholder is cut,
    /// so the words stand over the field instead.
    private var note: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            if typeSize.isAccessibilitySize {
                Text(Copy.notePlaceholder)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
                    .accessibilityHidden(true)
            }
            TextField(typeSize.isAccessibilitySize ? "" : Copy.notePlaceholder, text: $viewModel.note, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(DesignTokens.Layout.requestNoteLines)
                .lilyMultilineField()
                .accessibilityLabel(Copy.notePlaceholder)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachRequestNote)
            if viewModel.isNoteTooLong {
                ValidationHint(AppBranding.Forms.tooLong(limit: AppConfig.Coaches.noteMaxLength))
                    .font(.footnote)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
            }
        }
    }

    /// The button stays as it is while the request is out; the view model drops a second tap.
    private var submit: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            AsyncButton(Copy.submit, action: submitAction)
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.coachRequestSubmit)
            Text(Copy.approval(coach.shownName))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }
}
