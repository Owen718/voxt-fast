import SwiftUI

struct PrivacySection: View {
    let historyStore: TranscriptionHistoryStore
    @AppStorage(AppPreferenceKey.historyRetentionPeriod) private var retention = HistoryRetentionPeriod.ninetyDays.rawValue
    @AppStorage(AppPreferenceKey.historyCleanupEnabled) private var cleanupEnabled = true
    @AppStorage(AppPreferenceKey.historyAudioStorageEnabled) private var saveAudio = false
    @State private var pendingRetention: HistoryRetentionPeriod?

    private var retentionBinding: Binding<String> {
        Binding(get: { cleanupEnabled ? retention : HistoryRetentionPeriod.forever.rawValue }, set: { value in
            guard let next = HistoryRetentionPeriod(rawValue: value) else { return }
            let current = cleanupEnabled ? HistoryRetentionPeriod(rawValue: retention) ?? .ninetyDays : .forever
            if let nextDays = next.days, nextDays < (current.days ?? Int.max) {
                pendingRetention = next
            } else {
                applyRetention(next)
            }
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
        .confirmationDialog(AppLocalization.localizedString("Shorten history retention?"), isPresented:
            Binding(get: { pendingRetention != nil }, set: { if !$0 { pendingRetention = nil } }),
            titleVisibility: .visible) {
                if let period = pendingRetention {
                    Button(AppLocalization.localizedString("Delete Older History"), role: .destructive) {
                        applyRetention(period)
                    }
                }
                Button(AppLocalization.localizedString("Cancel"), role: .cancel) { pendingRetention = nil }
            } message: {
                Text(AppLocalization.localizedString("Older entries and their recorded audio will be deleted immediately. This cannot be undone."))
            }
    }

    private func applyRetention(_ period: HistoryRetentionPeriod) {
        pendingRetention = nil
        UserDefaults.standard.set(period.rawValue, forKey: AppPreferenceKey.historyRetentionPeriod)
        UserDefaults.standard.set(period != .forever, forKey: AppPreferenceKey.historyCleanupEnabled)
        retention = UserDefaults.standard.string(forKey: AppPreferenceKey.historyRetentionPeriod) ?? HistoryRetentionPeriod.ninetyDays.rawValue
        cleanupEnabled = UserDefaults.standard.bool(forKey: AppPreferenceKey.historyCleanupEnabled)
        historyStore.updateRetentionPolicy()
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
