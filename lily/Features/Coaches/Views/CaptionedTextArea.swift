import SwiftUI

/// A growing text field under the words that say what it is for, with the hint that it holds too much while it
/// does. The words stand over the field where it opens filled in and a placeholder would never show (`.over`);
/// elsewhere they are the field's placeholder, and stand over it only at the accessibility type sizes, where a
/// placeholder is cut (`.placeholder`). VoiceOver reads them as the field's label either way.
struct CaptionedTextArea<Beside: View>: View {
    enum Caption {
        /// Always over the field, which shows no placeholder.
        case over
        /// The field's placeholder; over the field at the accessibility type sizes.
        case placeholder
    }

    let title: String
    @Binding var text: String
    let lines: ClosedRange<Int>
    let identifier: String
    /// The limit the text is over; `nil` while it is within it.
    let crossedLimit: Int?
    var caption = Caption.placeholder
    /// The focus the field reports and takes; `nil` where nothing asks for it.
    var focus: FocusState<Bool>.Binding?
    /// What stands beside the field, at its foot: a composer's send.
    @ViewBuilder var beside: () -> Beside
    @Environment(\.dynamicTypeSize) private var typeSize

    private var standsOver: Bool { caption == .over || typeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            if standsOver {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
                    .accessibilityHidden(true)
            }
            if Beside.self == EmptyView.self {
                field
            } else {
                HStack(alignment: .bottom, spacing: DesignTokens.Spacing.sm) {
                    field
                    beside()
                }
            }
            if let crossedLimit {
                ValidationHint(AppBranding.Forms.tooLong(limit: crossedLimit))
                    .font(.footnote)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
            }
        }
    }

    private var field: some View {
        focusing(TextField(standsOver ? "" : title, text: $text, axis: .vertical))
            .textInputAutocapitalization(.sentences)
            .lineLimit(lines)
            .lilyMultilineField()
            .accessibilityLabel(title)
            .accessibilityIdentifier(identifier)
    }

    /// The focus is bound on the field itself, before anything styles it.
    @ViewBuilder
    private func focusing(_ field: TextField<Text>) -> some View {
        if let focus {
            field.focused(focus)
        } else {
            field
        }
    }
}

extension CaptionedTextArea where Beside == EmptyView {
    /// The field alone, with nothing beside it.
    init(title: String,
         text: Binding<String>,
         lines: ClosedRange<Int>,
         identifier: String,
         crossedLimit: Int?,
         caption: Caption = .placeholder,
         focus: FocusState<Bool>.Binding? = nil) {
        self.init(title: title,
                  text: text,
                  lines: lines,
                  identifier: identifier,
                  crossedLimit: crossedLimit,
                  caption: caption,
                  focus: focus,
                  beside: { EmptyView() })
    }
}
