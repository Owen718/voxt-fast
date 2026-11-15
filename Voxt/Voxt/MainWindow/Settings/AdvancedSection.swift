import SwiftUI

struct AdvancedSection: View {
    @ObservedObject var model: MainWindowModel
    @State private var expanded = false
    @State private var showingLogs = false

    var body: some View {
        PanelSection {
            DisclosureGroup(isExpanded: $expanded) {
                VStack(alignment: .leading, spacing: 12) {
                    Button(AppLocalization.localizedString("Export diagnostic logs")) { showingLogs = true }
                    Button(AppLocalization.localizedString("Run setup again")) { model.openOnboarding() }
                    Button(AppLocalization.localizedString("Open all settings")) { model.openClassicSettings() }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)
            } label: {
                Text(AppLocalization.localizedString("Advanced")).fontWeight(.semibold)
            }
            .padding(12)
        }
        .onAppear { if model.settingsAnchor == .advanced { expanded = true } }
        .onChange(of: model.settingsAnchor) { _, anchor in
            if anchor == .advanced { expanded = true }
        }
        .sheet(isPresented: $showingLogs) { LogsViewerSheet() }
    }
}

struct SettingsAboutLine: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            ?? AppLocalization.localizedString("Version metadata missing")
    }

    var body: some View {
        HStack(spacing: 4) {
            Text(AppLocalization.format("Voxt Fast %@ · Based on Voxt ·", version))
            Link(AppLocalization.localizedString("GitHub"), destination: URL(string: "https://github.com/hehehai/voxt")!)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 4)
    }
}
