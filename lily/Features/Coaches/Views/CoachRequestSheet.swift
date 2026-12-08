import SwiftUI

/// The request for the chosen session, over the grid at half height: what is asked for (the coach and the offer, the
/// day and time, the place, the price), an optional note, and the one button, with a line that the coach approves
/// each request. The schedule's view model sends it and closes the sheet; a refusal shows in the popup mounted here.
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

    private typealias Copy = AppBranding.Coaches.Request

    private var coach: Coach { viewModel.coach }
    private var offer: CoachOffer? { coach.offer(id: request.offerID) }

    var body: some View {
        NavigationStack {
            ContentScreen {
                ScrollView {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                        summary
                        note
                        submit
                    }
                    .padding(DesignTokens.Layout.screenMargin)
                    .readableColumn()
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(Copy.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppBranding.Forms.cancel, role: .cancel) { dismiss() }
                        .lilyToolbarTextButton()
                        .disabled(viewModel.isRequesting)
                }
            }
            .tint(Color.lilyAccent)
        }
        // Half is room enough for the summary and the button; the accessibility type sizes need the whole sheet,
        // and so does a regular width's form sheet, which is shorter than a phone's.
        .presentationDetents(typeSize.isAccessibilitySize || layoutMode.isRegular ? [.large] : [.medium, .large])
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isRequesting)
    }

    private var summary: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Label(AppBranding.Groups.caption([coach.shownName] + (offer.map { [$0.name] } ?? [])),
                      systemImage: DesignTokens.Symbols.profile)
                Label(format.session(from: request.startsAt, to: end), systemImage: DesignTokens.Symbols.time)
                Label(coach.locationName, systemImage: DesignTokens.Symbols.location)
                if let offer {
                    Label(offer.isFree ? offer.priceText : Copy.paidOnTheSpot(offer.priceText),
                          systemImage: DesignTokens.Symbols.price)
                }
            }
            .labelStyle(.iconColumn)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachRequestSummary)
    }

    /// `nil` keeps the button off while the note is over its limit.
    private var submitAction: (() async -> Void)? {
        guard !viewModel.isNoteTooLong else { return nil }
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
