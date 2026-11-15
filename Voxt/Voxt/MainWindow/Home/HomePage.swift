// HomePage.swift
// What users see first: whether dictation works, the shortcut, a box to try it, and recent dictations.

import SwiftUI
import Combine

struct HomePage: View {
    @ObservedObject var model: MainWindowModel
    @State private var shortcut = DictationShortcut.current()
    @State private var trialText = ""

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
            RecentDictations(historyStore: model.historyStore) { model.page = .history }
        }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).receive(on: RunLoop.main)) { _ in
            let latest = DictationShortcut.current()
            if latest != shortcut { shortcut = latest }
        }
    }

    private var trialPrompt: String {
        switch shortcut.behavior {
        case .longPress: return AppLocalization.format("Click here, then hold %@ and say a sentence.", shortcut.phrase)
        case .tap, .doubleTap: return AppLocalization.format("Click here, then press %@ and say a sentence.", shortcut.phrase)
        }
    }
}
