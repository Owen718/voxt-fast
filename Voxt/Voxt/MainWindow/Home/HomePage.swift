// HomePage.swift
// Placeholder; see docs/ui-redesign.md §5.

import SwiftUI

struct HomePage: View {
    @ObservedObject var model: MainWindowModel

    var body: some View {
        PageContainer(title: AppLocalization.localizedString("Home")) {
            Text(verbatim: "TODO")
        }
    }
}
