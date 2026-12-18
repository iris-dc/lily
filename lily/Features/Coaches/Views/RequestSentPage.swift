import SwiftUI

/// What a session request's sheet turns into once the request went through: that it was sent and that the coach
/// approves each request, the session as a card with how it now stands, "Say hello" where the coach can be
/// written to, and Done, which closes the sheet as a swipe down does. Drawn from the booking as it was answered,
/// so nothing here moves when the coach behind it is read again.
struct RequestSentPage: View {
    let model: RequestSentModel
    let format: SessionTimeFormat
    let onDone: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private var booking: Booking { model.booking }

    var body: some View {
        RequestSentFrame(caption: AppBranding.Coaches.Request.approval(booking.shownCoachName),
                         identifier: AccessibilityIdentifiers.requestSent,
                         onDone: onDone) {
            summary
            if model.offersHello {
                SayHelloSection(model: model)
            }
        }
    }

    /// The session as its card in My sessions will show it: the coach, the offer with its length and price, the
    /// day and the hours, the place, and how the booking stands.
    private var summary: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                person {
                    AvatarCircle(initials: booking.shownCoachName.initials, size: DesignTokens.Layout.avatarMedium)
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                        Text(booking.shownCoachName)
                            .font(LilyTheme.Fonts.itemTitle)
                        SessionFacts(booking: booking, moment: model.moment, format: format, showsPlace: true)
                    }
                    .multilineTextAlignment(.leading)
                }
                SessionMark(booking: booking, now: model.moment)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(AccessibilityIdentifiers.requestSentStatus)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.requestSentSummary)
    }

    /// The initials beside the lines; over them at the accessibility type sizes, where a column beside would
    /// leave the lines no width.
    private var person: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DesignTokens.Spacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: DesignTokens.Spacing.md))
    }
}

/// The frame of the page a request's sheet turns into once the request went through, a session's and a pack's
/// alike: the mark in the accent over "Request sent" and the line that says what comes next, then what was asked
/// for, which the caller draws, and Done under what scrolls, which closes the sheet as a swipe down does. A page
/// with something else to say (a pack the caller holds already) hands in its own title and names its button.
struct RequestSentFrame<Content: View>: View {
    var title = AppBranding.Coaches.RequestSent.title
    /// The line under the title: who approves what.
    let caption: String
    /// How a test finds the page.
    let identifier: String
    /// What the sheet's one button says.
    var doneTitle = AppBranding.done
    let onDone: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(spacing: DesignTokens.Spacing.xl) {
                header
                content()
            }
            .padding(DesignTokens.Layout.screenMargin)
            .readableColumn()
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) { done }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    /// The mark in the accent over the centred title and the line that says what comes next.
    private var header: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            Image(systemName: DesignTokens.Symbols.requestSent)
                .font(.system(size: DesignTokens.Layout.requestSentGlyph))
                .foregroundStyle(Color.lilyAccent)
                .accessibilityHidden(true)
            DetailTitle(title: title, caption: caption)
        }
        .frame(maxWidth: .infinity)
    }

    /// The sheet's one button, under what scrolls, at the metrics of a flow's last button. A tap the page's
    /// model has reason to drop (a first message on its way) is dropped there.
    private var done: some View {
        Button(doneTitle, action: onDone)
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.requestSentDone)
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .padding(.vertical, DesignTokens.Spacing.md)
            .readableColumn()
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    if let marta = coaches[MockCoachFixtures.martaID], let offer = marta.offers.first {
        let booking = Booking(id: CoachOffer.newID(),
                              coach: marta,
                              bookerId: MockCoachFixtures.callerMarker,
                              bookerName: AppBranding.Groups.Create.mockOwnerName,
                              offer: offer,
                              startsAt: .now.addingTimeInterval(.day),
                              createdAt: .now)
        ContentScreen {
            RequestSentPage(model: RequestSentModel(booking: booking,
                                                    moment: .now,
                                                    messaging: dependencies.makeSessionMessenger(),
                                                    logger: dependencies.logger),
                            format: SessionTimeFormat()) {}
        }
    }
}
