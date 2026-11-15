// HomePage.swift
// What users see first: whether dictation works, the shortcut, a box to try it, and recent dictations.

import SwiftUI
import Combine

struct HomePage: View {
    @ObservedObject var model: MainWindowModel
    @State private var shortcut = DictationShortcut.current()
    @State private var trialText = ""
    @State private var weeklySummary: String?

    var body: some View {
        PageContainer(title: AppLocalization.localizedString("Home")) {
            ReadinessStatusBar(
                readiness: model.readiness,
                mlxModelManager: model.mlxModelManager,
                customLLMManager: model.customLLMManager
            )
            ShortcutCard(shortcut: shortcut) { model.showSettings(.dictation) }
            PanelSection(
                title: AppLocalization.localizedString("Try it"),
                footer: AppLocalization.localizedString("An ordinary text box: if your words appear here, dictation works.")
            ) {
                TextField(trialPrompt, text: $trialText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(3, reservesSpace: true)
                    .padding(12)
            }
            RecentDictations(
                historyStore: model.historyStore,
                showAll: { model.page = .history },
                turnOnHistory: { model.showSettings(.privacy) }
            )
            if let weeklySummary {
                Text(weeklySummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 2)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).receive(on: RunLoop.main)) { _ in
            let latest = DictationShortcut.current()
            if latest != shortcut { shortcut = latest }
        }
        .task { loadWeeklySummary() }
    }

    private var trialPrompt: String {
        switch shortcut.behavior {
        case .longPress: return AppLocalization.format("Click here, then hold %@ and say a sentence.", shortcut.phrase)
        case .tap, .doubleTap: return AppLocalization.format("Click here, then press %@ and say a sentence.", shortcut.phrase)
        }
    }

    /// "Past 7 days: 1,092 characters · about 264 per minute"; nothing when there was no dictation.
    private func loadWeeklySummary() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
        model.historyStore.reportMetrics(dayStarts: days) { metrics in
            guard let metrics else { return }
            let characters = metrics.dailyCharacters.values.reduce(0, +)
            guard characters > 0 else {
                weeklySummary = nil
                return
            }
            var parts = [AppLocalization.format("Past 7 days: %@ characters", characters.formatted(.number.locale(AppLocalization.locale)))]
            if metrics.totalDictationSeconds >= 1 {
                let perMinute = Int(Double(metrics.totalCharacters) / metrics.totalDictationSeconds * 60)
                parts.append(AppLocalization.format("about %d per minute", perMinute))
            }
            weeklySummary = parts.joined(separator: " · ")
        }
    }
}
