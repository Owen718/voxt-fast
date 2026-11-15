// SettingsPage.swift
// Placeholder; see docs/ui-redesign.md §5.4. The panel below only shows how the shared components look.

import SwiftUI

struct SettingsPage: View {
    @ObservedObject var model: MainWindowModel
    @State private var sampleToggle = true
    @State private var sampleChoice = 0

    var body: some View {
        PageContainer(title: AppLocalization.localizedString("Settings")) {
            PanelSection(title: "Sample", footer: "Footer text explains the group in one sentence.") {
                PanelRow(title: "Toggle row", detail: "One-line explanation of what it does.") {
                    Toggle("", isOn: $sampleToggle).labelsHidden().toggleStyle(.switch)
                }
                PanelRow(title: "Picker row") {
                    Picker("", selection: $sampleChoice) {
                        Text(verbatim: "Hold to talk").tag(0)
                        Text(verbatim: "Press to toggle").tag(1)
                    }
                    .labelsHidden().pickerStyle(.segmented).fixedSize()
                }
                PanelRow(title: "Button row") {
                    Button("Download") {}
                }
            }
        }
    }
}
