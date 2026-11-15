// DictionaryPage.swift
// Placeholder; see docs/ui-redesign.md §5.

import SwiftUI

struct DictionaryPage: View {
    @ObservedObject var model: MainWindowModel

    var body: some View {
        PageContainer(title: AppLocalization.localizedString("Dictionary")) {
            Text(verbatim: "TODO")
        }
    }
}
