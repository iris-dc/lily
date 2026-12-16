import SwiftUI

/// The request for the chosen session, over the grid at half height: what is asked for (the coach and the offer, the
/// day and time, the place, the price), an optional note, and the one button, with a line that the coach approves
/// each request. Where the caller holds a pack of the offer with a session left, the session is taken from it:
/// "From your pack · 2 left" stands in the price's place, over a switch that pays for this one instead. While
/// the caller's packs are still being read, neither is known: the price's place is the space the line is awaited
/// in, the button is off, and what the read answers fades in. The switch is off while the request is out. The
/// form is the schedule's (`viewModel`), which sends it; a refusal shows in the popup mounted here. Once the
/// request went through, the sheet is its host's (`RequestSheetHost`, which the Coaches tab presents it from)
/// and turns into "Request sent" (`RequestSentPage`) as one change: the form fades into the sent page where it
/// stands while the sheet grows to its whole height. The fade is the sheet's own, keyed on the request having
/// gone through, a fade in place under either motion preference; the growth is the system's, of the height
/// chosen among the two the sheet always offers (`RequestSheetHeight`), under Reduce Motion too. Done there,
/// or one swipe down, closes it over where the host led the caller on to under it: a drag that leaves the
/// sent page below its whole height is the close. A sheet that holds the choice of a pack is not lowered to
/// half, where its card has no room.
/// On a regular width it is a form sheet at its whole height: half of that one cut the line under the button.
struct CoachRequestSheet: View {
    let host: SessionRequestSheetHost
    @Bindable var viewModel: CoachScheduleViewModel
    /// The request as the sheet was opened for it: its start and offer do not change while it is up.
    let request: BookingRequest
    let format: SessionTimeFormat
    let errorCenter: ErrorCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.layoutMode) private var layoutMode
    /// How tall the sheet stands: whole once it has offered the choice between a pack and the price, a card
    /// more than half has room for, whatever becomes of the pack while it is up, and once it says the request
    /// was sent.
    @State private var height: RequestSheetHeight

    private typealias Copy = AppBranding.Coaches.Request

    /// A sheet that opens with the choice of a pack opens at its whole height, not at half and then up.
    init(host: SessionRequestSheetHost, standing: SessionRequestStanding, errorCenter: ErrorCenter) {
        self.host = host
        _viewModel = Bindable(wrappedValue: standing.form)
        request = standing.request
        format = SessionTimeFormat(calendar: standing.form.calendar)
        self.errorCenter = errorCenter
        _height = State(initialValue: RequestSheetHeight(offersPackChoice: standing.form.offersPackChoice))
    }

    private var coach: Coach { viewModel.coach }
    private var offer: CoachOffer? { coach.offer(id: request.offerID) }
    private var isSent: Bool { host.sent != nil }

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
        .presentationDetents(detents, selection: detent)
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isRequesting || host.isHeld)
        .onChange(of: viewModel.offersPackChoice) { raise() }
        .onChange(of: isSent) { raise() }
    }

    /// Half is room enough for the request's summary and its button; the accessibility type sizes need the whole
    /// sheet, and so does a regular width's form sheet, which is shorter than a phone's.
    private var halfHoldsTheForm: Bool { !typeSize.isAccessibilitySize && !layoutMode.isRegular }

    /// The same heights whatever the sheet comes to hold: a request that comes to offer the choice of a pack,
    /// and "Request sent", which holds more and a field the keyboard must leave in sight, move the chosen one.
    private var detents: Set<PresentationDetent> {
        Set(height.offered(halfHoldsTheForm: halfHoldsTheForm).map { Self.detent(of: $0) })
    }

    private static func detent(of stand: RequestSheetHeight.Stand) -> PresentationDetent {
        stand == .whole ? .large : .medium
    }

    /// Read from where the sheet stands, so the heights on offer and the one chosen never disagree.
    private var detent: Binding<PresentationDetent> {
        Binding(get: { Self.detent(of: height.stand(halfHoldsTheForm: halfHoldsTheForm)) },
                set: { dragged(to: $0 == .large ? .whole : .half) })
    }

    /// The user's drag came to rest. One that ends "Request sent" closes the sheet as Done does; while a
    /// first message is on its way the close is not taken, and the drag is not followed.
    private func dragged(to stand: RequestSheetHeight.Stand) {
        if height.dragged(to: stand, sent: isSent, held: host.isHeld) { host.finish() }
    }

    /// The sheet holds more than half has room for: it grows to its whole height. The growth is the system's
    /// change of a sheet's height and runs under either motion preference, as a sheet's rise does: a
    /// transaction without animations does not reach it.
    private func raise() {
        height.holds(packChoice: viewModel.offersPackChoice, sent: isSent)
    }

    @ViewBuilder private var page: some View {
        if let sent = host.sent {
            RequestSentPage(model: sent, format: format) { host.finish() }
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
                Label(coach.placeLine, systemImage: DesignTokens.Symbols.location)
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
