import SwiftUI

/// The small search field that narrows what a screen already holds: the magnifier, a placeholder and the glass
/// capsule, one look for the type pickers (the wizard's grid, the compact chips) and Find's coaches. The caller owns
/// the query and names the field for its tests; the placeholder is the type pickers' unless another is given. The
/// magnifier's size is the field's own, wherever it stands (a sheet raised from a toolbar brings larger glyphs).
struct TypeSearchField: View {
    @Binding var query: String
    let identifier: String
    var prompt: String = AppBranding.Create.typeSearch

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: DesignTokens.Symbols.search)
                .imageScale(.medium)
                .foregroundStyle(.secondary)
            TextField(prompt, text: $query)
                .autocorrectionDisabled()
                .accessibilityIdentifier(identifier)
        }
        .lilyField()
    }
}

#if DEBUG
#Preview {
    @Previewable @State var query = ""
    ContentScreen {
        TypeSearchField(query: $query, identifier: "")
            .padding()
    }
}
#endif
