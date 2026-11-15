import SwiftUI

struct PrivacySection: View {
    let historyStore: TranscriptionHistoryStore
    @AppStorage(AppPreferenceKey.historyRetentionPeriod) private var retention = HistoryRetentionPeriod.ninetyDays.rawValue
    @AppStorage(AppPreferenceKey.historyCleanupEnabled) private var cleanupEnabled = true
    @AppStorage(AppPreferenceKey.historyAudioStorageEnabled) private var saveAudio = false

    private var retentionBinding: Binding<String> {
        Binding(get: { cleanupEnabled ? retention : HistoryRetentionPeriod.forever.rawValue }, set: { value in
            UserDefaults.standard.set(value, forKey: AppPreferenceKey.historyRetentionPeriod)
            UserDefaults.standard.set(value != HistoryRetentionPeriod.forever.rawValue, forKey: AppPreferenceKey.historyCleanupEnabled)
            retention = UserDefaults.standard.string(forKey: AppPreferenceKey.historyRetentionPeriod) ?? HistoryRetentionPeriod.ninetyDays.rawValue
            cleanupEnabled = UserDefaults.standard.bool(forKey: AppPreferenceKey.historyCleanupEnabled)
            historyStore.updateRetentionPolicy()
        })
    }

    var body: some View {
        PanelSection(title: AppLocalization.localizedString("History & Privacy")) {
            PanelRow(title: AppLocalization.localizedString("Dictation history"),
                     detail: AppLocalization.localizedString("This build always saves dictation history on this Mac."))
            PanelRow(title: AppLocalization.localizedString("Keep history")) {
                Picker(AppLocalization.localizedString("Keep history"), selection: retentionBinding) {
                    ForEach(retentionOptions) { period in
                        Text(period.title).tag(period.rawValue)
                    }
                }
                .labelsHidden().frame(width: 150)
            }
            SettingsToggleRow(title: AppLocalization.localizedString("Save recorded audio"), isOn:
                SettingsStoredBinding.bool($saveAudio, key: AppPreferenceKey.historyAudioStorageEnabled))
        }
    }

    private var retentionOptions: [HistoryRetentionPeriod] {
        var options = HistoryRetentionPeriod.allCases
        if let current = HistoryRetentionPeriod(rawValue: retention), current != .forever, !options.contains(current) {
            options.append(current)
        }
        options.append(.forever)
        return options
    }
}
