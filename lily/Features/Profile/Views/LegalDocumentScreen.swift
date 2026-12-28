import SwiftUI

/// Either legal reading screen by its document: what the sign-up footnote's links push inside the sign-in sheet,
/// so the documents read there exactly as they do from Settings.
struct LegalDocumentScreen: View {
    let document: LegalDocument
    let language: AppLanguage

    var body: some View {
        switch document {
        case .terms: TermsScreen(language: language)
        case .privacy: PrivacyPolicyScreen(language: language)
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        LegalDocumentScreen(document: .terms, language: .english)
    }
}
#endif
