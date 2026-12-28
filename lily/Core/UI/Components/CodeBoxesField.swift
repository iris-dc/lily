import SwiftUI

/// A one-time code as a row of boxes, one digit in each, over a single text field: the field takes the typing, a
/// paste and the code the keyboard offers from Mail or Messages, and draws nothing itself; the boxes draw what it
/// holds, with the accent rim on the box the next digit lands in. The field is set in the digits' own font, so its
/// touch area is the digits' height (a long press there brings Paste), and a tap anywhere else on the row focuses it.
/// Its caret is held at the end, where the rim says the next digit goes: a tap on the unseen text would put it
/// among the digits.
struct CodeBoxesField<Focus: Hashable>: View {
    @Binding var code: String
    let length: Int
    /// What the field is called to VoiceOver, in place of a placeholder.
    let label: String
    let identifier: String
    /// The caller's focus and the value it reads while this field has it. Bound on the text field itself, the one
    /// focus the field has: a second binding, or one on the row around it, is a second opinion on who is focused.
    let focus: FocusState<Focus?>.Binding
    let focusValue: Focus
    @State private var selection: TextSelection?

    var body: some View {
        ZStack {
            boxes
            field
        }
        .contentShape(.rect)
        .simultaneousGesture(TapGesture().onEnded { focus.wrappedValue = focusValue })
    }

    private var isFocused: Bool { focus.wrappedValue == focusValue }

    private var field: some View {
        TextField("", text: $code, selection: $selection)
            .keyboardType(.numberPad)
            .textContentType(.oneTimeCode)
            .font(LilyTheme.Fonts.codeDigit)
            .foregroundStyle(.clear)
            .tint(.clear)
            .focused(focus, equals: focusValue)
            .accessibilityLabel(label)
            .accessibilityIdentifier(identifier)
            // Corrected after the fact, not in the binding: a binding that refuses a keystroke leaves the field
            // holding it, and the next delete then removes a character nobody sees.
            .onChange(of: code) { _, typed in
                let digits = CodeDigits.sanitized(typed, length: length)
                if digits != typed { code = digits }
            }
            .onChange(of: selection) { holdCaretAtEnd() }
    }

    private func holdCaretAtEnd() {
        guard selection != nil else { return }
        let end = TextSelection(insertionPoint: code.endIndex)
        if selection != end { selection = end }
    }

    /// No `GlassEffectContainer` around the boxes: it draws its glass over the rim, which then reads as a dim line.
    private var boxes: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            ForEach(0..<length, id: \.self, content: box)
        }
        .accessibilityHidden(true)
    }

    private func box(_ index: Int) -> some View {
        Text(digit(at: index))
            .font(LilyTheme.Fonts.codeDigit)
            .monospacedDigit()
            .minimumScaleFactor(DesignTokens.Layout.codeDigitMinimumScale)
            .lineLimit(1)
            .frame(maxWidth: .infinity, minHeight: DesignTokens.Layout.codeBoxHeight)
            .lilyGlass(in: .rect(cornerRadius: DesignTokens.Radius.md))
            .overlay {
                if index == cursorIndex {
                    RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        .strokeBorder(Color.lilyAccent, lineWidth: DesignTokens.Layout.codeBoxCursorWidth)
                }
            }
    }

    private func digit(at index: Int) -> String {
        let digits = Array(code)
        return index < digits.count ? String(digits[index]) : ""
    }

    /// The box the next digit lands in while the field has the focus; the last one once the code is whole.
    private var cursorIndex: Int? {
        isFocused ? min(code.count, length - 1) : nil
    }
}

/// The digits 0 to 9 alone, in ASCII whatever script they were typed in, and no more than the code holds: what a
/// paste or a held key leaves in a one-time code's field. Apart from the generic field, so it is asked without
/// naming a focus type.
nonisolated enum CodeDigits {
    static func sanitized(_ text: String, length: Int) -> String {
        let digits = text.compactMap(\.wholeNumberValue).filter { (0...9).contains($0) }
        return digits.prefix(length).map(String.init).joined()
    }
}

#if DEBUG
#Preview {
    @Previewable @State var code = "12"
    @Previewable @FocusState var focus: Bool?
    ContentScreen {
        CodeBoxesField(code: $code, length: 6, label: "Code", identifier: "code", focus: $focus, focusValue: true)
            .padding()
    }
}
#endif
