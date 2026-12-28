import SwiftUI

/// General availability as rows, one per weekly rule ("Mon – Fri" over "08:00 – 17:00"), each opening its editor,
/// and under them the way to add one, or why there is none. The wizard's last step and the schedule page behind
/// the dashboard both draw it; what a row pushes is the caller's, since each stack takes its own values.
struct CoachRulesList<Route: Hashable>: View {
    let rules: [WeeklyHours]
    let canAdd: Bool
    /// What a row pushes for the rule at this index; `nil` asks for a new rule's editor.
    let route: (Int?) -> Route

    private typealias Copy = AppBranding.Coaches.Hours

    var body: some View {
        let format = SessionTimeFormat()
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            if rules.isEmpty {
                Text(Copy.none)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(rules.enumerated()), id: \.offset) { index, rule in
                GlassNavigationRow(value: route(index), identifier: AccessibilityIdentifiers.coachRuleRow(index)) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                        Text(format.weekdays(rule.days))
                        Text(format.hours(from: rule.from, to: rule.to))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .multilineTextAlignment(.leading)
                }
            }
            if canAdd {
                NavigationLink(value: route(nil)) {
                    Label(Copy.add, systemImage: DesignTokens.Symbols.create)
                }
                .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachRuleAdd)
            } else {
                Text(Copy.limit)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachRules)
    }
}

/// One rule's editor: the weekdays it holds on as chips, from the calendar's first weekday, and its two ends, each
/// picked from the half hours of the day. Save hands the rule to the caller, which keeps it in a draft or saves the
/// coach, and the page leaves once that stands.
struct CoachRuleEditorPage: View {
    @State private var draft: HoursRuleDraft
    @State private var isBusy = false
    /// The draft as the page opened with it: a stored rule has nothing to save until something changed.
    private let opened: HoursRuleDraft
    @Environment(\.dismiss) private var dismiss
    private let isNew: Bool
    private let standsInWizard: Bool
    /// Why the coach's last save of a rule was refused, shown under the fields.
    private let refusal: String?
    private let save: (WeeklyHours) async -> Bool
    private let delete: () async -> Bool
    /// Told what the page holds whenever it changes, by a host that may have to make the page again.
    private var onTyped: ((HoursRuleDraft) -> Void)?

    private typealias Copy = AppBranding.Coaches.Hours

    /// `typed` is what an earlier instance of this page held, which a page made again starts from.
    init(draft: HoursRuleDraft,
         typed: HoursRuleDraft? = nil,
         isNew: Bool,
         standsInWizard: Bool,
         refusal: String? = nil,
         save: @escaping (WeeklyHours) async -> Bool,
         delete: @escaping () async -> Bool) {
        _draft = State(initialValue: typed ?? draft)
        opened = draft
        self.isNew = isNew
        self.standsInWizard = standsInWizard
        self.refusal = refusal
        self.save = save
        self.delete = delete
    }

    var body: some View {
        CoachEditorGround(standsInWizard: standsInWizard) {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    DetailSection(title: Copy.days) { dayChips }
                    timesCard
                    WizardIssueHint(message: draft.issues.first.map(Copy.message(for:)) ?? refusal)
                    if !isNew {
                        AsyncButton(action: remove, label: { Label(Copy.delete, systemImage: DesignTokens.Symbols.delete) })
                            .lilyTextButton()
                            .accessibilityIdentifier(AccessibilityIdentifiers.coachRuleDelete)
                    }
                }
                .padding(DesignTokens.Layout.screenMargin)
                .readableColumn()
            }
        }
        .navigationTitle(isNew ? Copy.newTitle : Copy.editTitle)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isBusy)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                ToolbarSubmitButton(title: isNew ? AppBranding.GroupChats.add : AppBranding.Events.Edit.save,
                                    isEnabled: draft.rule != nil && (isNew || draft != opened),
                                    action: submit)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachRuleSave)
            }
        }
        .onChange(of: draft) { onTyped?(draft) }
    }

    private var dayChips: some View {
        FlowLayout(spacing: DesignTokens.Spacing.md, rowSpacing: 0) {
            ForEach(CoachWeekdays.ordered(), id: \.self) { day in
                ChoiceChip(title: CoachWeekdays.shortName(day), isSelected: draft.days.contains(day)) {
                    draft.toggle(day: day)
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.coachRuleDay(day))
            }
        }
    }

    /// The two ends, each a menu of the half hours it may stand on; a start moved past the end takes the end along.
    private var timesCard: some View {
        let format = SessionTimeFormat()
        return GlassCard {
            VStack(spacing: DesignTokens.Spacing.sm) {
                timeRow(Copy.from,
                        selection: Binding(get: { draft.from }, set: { draft.setStart($0) }),
                        times: HoursRuleDraft.starts,
                        format: format,
                        identifier: AccessibilityIdentifiers.coachRuleFrom)
                Divider()
                timeRow(Copy.to,
                        selection: $draft.to,
                        times: draft.ends,
                        format: format,
                        identifier: AccessibilityIdentifiers.coachRuleTo)
            }
        }
    }

    private func timeRow(_ title: String,
                         selection: Binding<ClockTime>,
                         times: [ClockTime],
                         format: SessionTimeFormat,
                         identifier: String) -> some View {
        LabeledContent(title) {
            Picker(title, selection: selection) {
                ForEach(times, id: \.self) { time in
                    Text(format.clock(time)).tag(time)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityIdentifier(identifier)
        }
    }

    /// The page leaves once the delete stands; a second tap while a write is out is dropped.
    private func remove() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        if await delete() { dismiss() }
    }

    /// A second tap while the save is out is dropped; the page leaves only once the rule stands.
    private func submit() async {
        guard !isBusy, let rule = draft.rule else { return }
        isBusy = true
        defer { isBusy = false }
        if await save(rule) { dismiss() }
    }
}

extension CoachRuleEditorPage {
    /// The page over an editor's draft, for the rule at `index` or a new one: a save and a delete are the
    /// editor's single edits, kept in the draft of someone who is no coach yet and stored at once for a coach.
    init(editor: CoachProfileEditor,
         index: Int?,
         standsInWizard: Bool,
         typed: HoursRuleDraft? = nil,
         onTyped: ((HoursRuleDraft) -> Void)? = nil) {
        self.init(draft: editor.ruleDraft(at: index),
                  typed: typed,
                  isNew: index == nil,
                  standsInWizard: standsInWizard,
                  refusal: editor.refusal.map(AppBranding.Coaches.Become.message(for:)),
                  save: { rule in await editor.apply { $0.put(rule, at: index) } },
                  delete: {
                      await editor.apply { draft in
                          if let index { draft.removeRule(at: index) }
                      }
                  })
        self.onTyped = onTyped
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        CoachRuleEditorPage(draft: HoursRuleDraft(), isNew: true, standsInWizard: false, save: { _ in true }, delete: { true })
    }
}
#endif
