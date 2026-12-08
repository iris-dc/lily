import SwiftUI

/// The review of a finished session, one sheet for the prompt, "Rate" and "Write a review". It rests as tall as
/// its question: the title, the session's line, five large empty stars and "Not now". A tap on a star grows it to
/// the whole form: the stars, the quick tags as choice chips, the optional text and "Post review", which stands
/// under the form on the sheet's foot, so the keyboard lifts it into view instead of covering it. "Not now" and
/// a swipe close it; the view model closes it once the review is posted or can no longer be.
struct CoachReviewSheet: View {
    @State private var viewModel: CoachReviewViewModel
    /// Whether the sheet stands at full height; it rests as tall as the question until a star is chosen.
    @State private var isLarge = false
    /// The question's height as last measured, which the resting sheet takes.
    @State private var questionHeight = DesignTokens.Layout.reviewPromptHeight
    private let errorCenter: ErrorCenter
    @FocusState private var isTextFocused: Bool
    @State private var position = ScrollPosition(edge: .top)
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Copy = AppBranding.Coaches.Review

    init(viewModel: CoachReviewViewModel, errorCenter: ErrorCenter) {
        _viewModel = State(initialValue: viewModel)
        self.errorCenter = errorCenter
    }

    var body: some View {
        ContentScreen {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: DesignTokens.Spacing.xl) {
                        question
                        starRow
                        if viewModel.isWriting { form }
                        if !pinsPost { notNow }
                    }
                    .padding([.horizontal, .bottom], DesignTokens.Layout.screenMargin)
                    .padding(.top, DesignTokens.Layout.sheetGrabberRoom + DesignTokens.Layout.sheetTopFadeHeight)
                    .padding(.bottom, pinsPost ? DesignTokens.Layout.pinnedBarFadeHeight : 0)
                    .readableColumn()
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                        if !viewModel.isWriting, height > 0 { questionHeight = height }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.immediately)
                .scrollPosition($position)
                // The line being typed stands at the form's end: brought clear of the fade above the foot.
                .onChange(of: TypingMark(isFocused: isTextFocused, text: viewModel.text)) { _, mark in
                    if mark.isFocused { position.scrollTo(edge: .bottom) }
                }
                // Scrolled rows fade out under the grabber's band instead of running on beneath it, and the
                // form's last rows above the foot instead of under its button.
                .mask {
                    VStack(spacing: 0) {
                        SheetTopFade()
                        if pinsPost {
                            BottomEdgeFade()
                        } else {
                            Rectangle()
                        }
                    }
                }
                if pinsPost { foot }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachReviewSheet)
        .presentationDetents([restDetent, .large], selection: detent)
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isPosting)
        .onChange(of: viewModel.isDone) {
            if viewModel.isDone { dismiss() }
        }
    }

    /// What moves while the text is typed: the focus and the text itself.
    private struct TypingMark: Equatable {
        let isFocused: Bool
        let text: String
    }

    /// Whether "Post review" stands on the sheet's foot: once the form is up. At the accessibility type sizes a
    /// foot would take the room the form needs, so there the button is the form's last row.
    private var pinsPost: Bool { viewModel.isWriting && !typeSize.isAccessibilitySize }

    /// The form's submit over "Not now"; while the text is typed the keyboard lifts the foot, which then holds
    /// the submit alone.
    private var foot: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            post
            if !isTextFocused { notNow }
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .padding(.vertical, DesignTokens.Spacing.md)
        .readableColumn()
    }

    /// As tall as the question; the whole sheet at the accessibility type sizes, where the question alone fills it.
    private var restDetent: PresentationDetent {
        typeSize.isAccessibilitySize ? .large : .height(questionHeight)
    }

    /// Read from where the sheet rests, so the detents on offer and the one selected never disagree.
    private var detent: Binding<PresentationDetent> {
        Binding(get: { isLarge ? .large : restDetent }, set: { isLarge = $0 == .large })
    }

    private var question: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            Text(viewModel.title)
                .font(LilyTheme.Fonts.sectionTitle)
                .tracking(DesignTokens.Typography.titleTracking)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(viewModel.sessionLine)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    /// Five stars, the chosen ones lit in the star colour, sharing a row of one width, so a larger type size
    /// grows the stars inside it and never the row past the sheet. They follow the type size only as far as
    /// five still stand side by side there.
    private var starRow: some View {
        HStack(spacing: 0) {
            ForEach(AppConfig.Coaches.starsRange, id: \.self) { star in
                let isLit = star <= viewModel.stars
                Button {
                    viewModel.rate(star)
                    isLarge = true
                } label: {
                    Image(systemName: isLit ? DesignTokens.Symbols.star : DesignTokens.Symbols.starEmpty)
                        .font(.largeTitle)
                        .imageScale(.large)
                        .foregroundStyle(isLit ? AnyShapeStyle(Color.lilyStar) : AnyShapeStyle(.secondary))
                        .tappableLabel()
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Copy.stars(star))
                .accessibilityAddTraits(star == viewModel.stars ? .isSelected : [])
                .accessibilityIdentifier(AccessibilityIdentifiers.coachReviewStar(star))
            }
        }
        .frame(maxWidth: DesignTokens.Layout.reviewStarsWidth)
        .dynamicTypeSize(...DesignTokens.Layout.reviewStarsLargestType)
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
            tags
            text
            if !pinsPost { post }
        }
        .transition(.opacity)
    }

    private var post: some View {
        AsyncButton(Copy.post, action: postAction)
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.coachReviewPost)
    }

    private var tags: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text(Copy.tagsCaption)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, DesignTokens.Spacing.xs)
            // The chips' hit areas keep the lines apart until the type outgrows them.
            FlowLayout(spacing: DesignTokens.Spacing.sm,
                       rowSpacing: typeSize.isAccessibilitySize ? DesignTokens.Spacing.sm : 0) {
                ForEach(ReviewTag.known, id: \.self) { tag in
                    ChoiceChip(title: tag.displayName, isSelected: viewModel.isChosen(tag)) { viewModel.toggle(tag) }
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachReviewTag(tag))
                }
            }
        }
    }

    /// The field says what it is for in its placeholder; at the accessibility type sizes a placeholder is cut, so
    /// the words stand over the field instead.
    private var text: some View {
        @Bindable var viewModel = viewModel
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            if typeSize.isAccessibilitySize {
                Text(Copy.textPlaceholder)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
                    .accessibilityHidden(true)
            }
            TextField(typeSize.isAccessibilitySize ? "" : Copy.textPlaceholder, text: $viewModel.text, axis: .vertical)
                .focused($isTextFocused)
                .textInputAutocapitalization(.sentences)
                .lineLimit(DesignTokens.Layout.reviewTextLines)
                .lilyMultilineField()
                .accessibilityLabel(Copy.textPlaceholder)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachReviewText)
            if viewModel.isTextTooLong {
                ValidationHint(AppBranding.Forms.tooLong(limit: AppConfig.Coaches.reviewTextMaxLength))
                    .font(.footnote)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
            }
        }
    }

    /// `nil` keeps the button off while the text is over its limit; a second tap while the post is out is the
    /// view model's to drop.
    private var postAction: (() async -> Void)? {
        guard !viewModel.isTextTooLong else { return nil }
        return { await viewModel.post() }
    }

    private var notNow: some View {
        Button(Copy.notNow) { dismiss() }
            .lilyTextButton()
            .disabled(viewModel.isPosting)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachReviewNotNow)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    Color.clear.sheet(isPresented: .constant(true)) {
        if let marta = coaches[MockCoachFixtures.martaID], let offer = marta.offers.first {
            let booking = Booking(id: MockCoachFixtures.callerFinishedBookingID,
                                  coach: marta,
                                  bookerId: "me",
                                  bookerName: "Me",
                                  offer: offer,
                                  startsAt: .now - .day,
                                  createdAt: .now - 2 * .day)
            CoachReviewSheet(viewModel: dependencies.makeCoachReviewViewModel(for: booking),
                             errorCenter: dependencies.errorCenter)
        }
    }
}
