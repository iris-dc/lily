import SwiftUI

/// Find's filter as a full-screen form, like the events filter: the sport, three sliders in one card (how far, the
/// price up to, the lowest rating) and the weekdays, with Reset in the bar while anything is active and a submit
/// that says how many coaches match. Every change applies at once; the submit only closes. A slider's "any" end
/// lifts its criterion. The submit is pinned under the form; where the form is taller than its room and the submit
/// would stand over its rows, it is the form's last row instead: at the accessibility type sizes, and on a regular
/// width, whose form sheet is shorter than a phone's screen.
struct CoachFilterSheet: View {
    let viewModel: CoachListViewModel
    let onDone: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.layoutMode) private var layoutMode

    private typealias Copy = AppBranding.Coaches.Filter
    private typealias Knobs = AppConfig.Coaches.Filter

    var body: some View {
        NavigationStack {
            ContentScreen {
                form
            }
            .navigationTitle(AppBranding.Events.Filter.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if viewModel.filter.isActive {
                        Button(AppBranding.Events.Filter.reset) { viewModel.clearFilter() }
                            .lilyToolbarTextButton()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !submitsInForm { pinnedSubmit }
            }
            .tint(Color.lilyAccent)
        }
    }

    /// Whether the submit is the form's last row rather than a bar pinned over it.
    private var submitsInForm: Bool { typeSize.isAccessibilitySize || layoutMode.isRegular }

    /// The three sliders share one card, each under its own name with what it stands on beside it, so the whole
    /// form shows above the submit at rest.
    private var form: some View {
        Form {
            Section(Copy.sport) { sportChips }
            Section {
                distanceChoice
                priceChoice
                ratingChoice
            }
            Section(Copy.availableOn) { dayChips }
            if submitsInForm {
                Section {
                    submit
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
        }
        .listSectionSpacing(DesignTokens.Spacing.sm)
        .scrollContentBackground(.hidden)
        .readableColumn()
    }

    /// The submit closes the sheet; while the answer for a newly picked sport is out it promises no number.
    private var submit: some View {
        Button(viewModel.awaitsAnswerForSport ? Copy.showPending : Copy.show(viewModel.visibleCoaches.count),
               action: onDone)
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.coachFilterSubmit)
    }

    private var pinnedSubmit: some View {
        submit
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .padding(.vertical, DesignTokens.Spacing.md)
            .readableColumn()
    }

    /// The events filter's picker, one sport at a time: the backend takes one `type`. Picking the chosen sport
    /// again lifts it, as "Any sport" does.
    private var sportChips: some View {
        EventTypeMultiCompactPicker(anyTitle: Copy.anySport,
                                    anyIdentifier: AccessibilityIdentifiers.coachFilterSportAny,
                                    selected: Set(viewModel.filter.sport.map { [$0] } ?? []),
                                    onSelectAny: { viewModel.updateFilter { $0.sport = nil } },
                                    onToggle: { sport in
                                        viewModel.updateFilter { $0.sport = $0.sport == sport ? nil : sport }
                                    })
    }

    /// Distance from the user's position; the far end is anywhere. Without a position the criterion cannot be
    /// judged, so the slider is replaced by a note.
    @ViewBuilder private var distanceChoice: some View {
        if viewModel.userLocation == nil {
            sliderRow(AppBranding.Events.Filter.distance, text: "") {
                Text(AppBranding.Events.Filter.locationUnavailable)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
            }
        } else {
            sliderRow(AppBranding.Events.Filter.distance, text: distanceText) {
                Slider(value: distanceKilometers, in: Knobs.distanceRangeKilometers, step: Knobs.distanceStepKilometers)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachFilterDistance)
            }
        }
    }

    private var distanceKilometers: Binding<Double> {
        let perKilometer = AppConfig.Events.metersPerKilometer
        let farEnd = Knobs.distanceRangeKilometers.upperBound
        return Binding(get: { viewModel.filter.maxDistanceMeters.map { min($0 / perKilometer, farEnd) } ?? farEnd },
                       set: { kilometers in
                           let meters = kilometers >= farEnd ? nil : kilometers * perKilometer
                           viewModel.updateFilter { $0.maxDistanceMeters = meters }
                       })
    }

    private var distanceText: String {
        guard let meters = viewModel.filter.maxDistanceMeters else { return Copy.anyDistance }
        return Measurement(value: meters, unit: UnitLength.meters).roadText()
    }

    /// The cheapest session's price, over the prices on the list; the far end is any price. The slider is always
    /// one that moves: a list without a price in the user's currency has no slider and says why, as the distance
    /// row does without a position.
    @ViewBuilder private var priceChoice: some View {
        if let scale = viewModel.priceScale {
            sliderRow(Copy.priceUpTo, text: viewModel.filter.maxPrice?.text ?? Copy.anyPrice) {
                Slider(value: Binding(get: { scale.position(of: viewModel.filter.maxPrice) },
                                      set: { position in viewModel.updateFilter { $0.maxPrice = scale.cap(at: position) } }),
                       in: scale.range,
                       step: scale.step)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachFilterPrice)
            }
        } else {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(Copy.priceUpTo)
                Text(Copy.noPrices(in: viewModel.priceCurrencyCode))
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachFilterPrice)
        }
    }

    /// The lowest average, on the floors the slider stops at; its near end is any rating.
    private var ratingChoice: some View {
        sliderRow(Copy.minimumRating, text: viewModel.filter.minRating.map(RatingStars.text) ?? Copy.anyRating) {
            Slider(value: ratingStop, in: 0...Double(Knobs.ratingFloors.count), step: 1)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachFilterRating)
        }
    }

    /// The slider counts stops: none, then one per floor.
    private var ratingStop: Binding<Double> {
        Binding(get: {
            let index = viewModel.filter.minRating.flatMap(Knobs.ratingFloors.firstIndex(of:))
            return index.map { Double($0 + 1) } ?? 0
        }, set: { stop in
            let index = Int(stop.rounded()) - 1
            let floor = Knobs.ratingFloors.indices.contains(index) ? Knobs.ratingFloors[index] : nil
            viewModel.updateFilter { $0.minRating = floor }
        })
    }

    /// Multi-select: a coach with hours on any chosen day matches; "Any day" is on while nothing is chosen.
    private var dayChips: some View {
        // The chips' hit areas keep the lines apart until the type outgrows them.
        FlowLayout(spacing: DesignTokens.Spacing.md,
                   rowSpacing: typeSize.isAccessibilitySize ? DesignTokens.Spacing.sm : 0) {
            ChoiceChip(title: Copy.anyDay, isSelected: viewModel.filter.days.isEmpty) {
                viewModel.updateFilter { $0.days = [] }
            }
            .accessibilityIdentifier(AccessibilityIdentifiers.coachFilterDayAny)
            ForEach(CoachWeekdays.ordered(), id: \.self) { day in
                ChoiceChip(title: CoachWeekdays.shortName(day), isSelected: viewModel.filter.days.contains(day)) {
                    viewModel.updateFilter { $0.toggle(day: day) }
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.coachFilterDay(day))
            }
        }
    }

    /// One criterion: its name with what the slider stands on at the trailing edge, and the slider under them at
    /// full width, so a long name in another language never squeezes it.
    private func sliderRow(_ title: String, text: String, @ViewBuilder control: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.sm) {
                Text(title)
                Spacer(minLength: 0)
                Text(text)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            control()
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    CoachFilterSheet(viewModel: dependencies.lists.coaches) {}
}
