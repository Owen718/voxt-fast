// HistoryPage.swift
// Placeholder; see docs/ui-redesign.md §5.

import SwiftUI

struct HistoryPage: View {
    @ObservedObject var model: MainWindowModel

    var body: some View {
        PageContainer(title: AppLocalization.localizedString("History")) {
            Text(verbatim: "TODO")
        }
    }
}
