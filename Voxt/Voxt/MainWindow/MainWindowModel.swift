// MainWindowModel.swift
// Page selection, navigation and shared dependencies of the fast build's main window.

import SwiftUI
import Combine

enum MainWindowPage: String, CaseIterable, Identifiable {
    case home
    case history
    case dictionary
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return AppLocalization.localizedString("Home")
        case .history: return AppLocalization.localizedString("History")
        case .dictionary: return AppLocalization.localizedString("Dictionary")
        case .settings: return AppLocalization.localizedString("Settings")
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house"
        case .history: return "clock.arrow.circlepath"
        case .dictionary: return "character.book.closed"
        case .settings: return "gearshape"
        }
    }
}

/// Groups of the settings page that other code can scroll to.
enum SettingsAnchor: String, CaseIterable {
    case dictation
    case cleanup
    case models
    case permissions
    case general
    case privacy
    case advanced
}

@MainActor
final class MainWindowModel: ObservableObject {
    @Published var page: MainWindowPage
    /// Set to scroll the settings page; the page clears it after scrolling.
    @Published var settingsAnchor: SettingsAnchor?

    let mlxModelManager: MLXModelManager
    let customLLMManager: CustomLLMModelManager
    let historyStore: TranscriptionHistoryStore
    let dictionaryStore: DictionaryStore
    let readiness: ReadinessMonitor
    let openClassicSettings: () -> Void
    let openOnboarding: () -> Void

    private var navigationObserver: AnyCancellable?

    init(
        target: SettingsNavigationTarget,
        mlxModelManager: MLXModelManager,
        customLLMManager: CustomLLMModelManager,
        historyStore: TranscriptionHistoryStore,
        dictionaryStore: DictionaryStore,
        openClassicSettings: @escaping () -> Void,
        openOnboarding: @escaping () -> Void
    ) {
        self.mlxModelManager = mlxModelManager
        self.customLLMManager = customLLMManager
        self.historyStore = historyStore
        self.dictionaryStore = dictionaryStore
        self.readiness = ReadinessMonitor(mlxModelManager: mlxModelManager, customLLMManager: customLLMManager)
        self.openClassicSettings = openClassicSettings
        self.openOnboarding = openOnboarding
        let destination = Self.destination(for: target)
        self.page = destination.page
        self.settingsAnchor = destination.anchor

        navigationObserver = NotificationCenter.default
            .publisher(for: .voxtSettingsNavigate)
            .compactMap { SettingsNavigationTarget(notification: $0) }
            .receive(on: RunLoop.main)
            .sink { [weak self] target in self?.navigate(to: target) }
    }

    func navigate(to target: SettingsNavigationTarget) {
        let destination = Self.destination(for: target)
        page = destination.page
        settingsAnchor = destination.anchor
    }

    func showSettings(_ anchor: SettingsAnchor) {
        page = .settings
        settingsAnchor = anchor
    }

    /// Maps the classic settings targets, which the menu bar and the rest of the app still use.
    static func destination(for target: SettingsNavigationTarget) -> (page: MainWindowPage, anchor: SettingsAnchor?) {
        switch target.tab {
        case .report: return (.home, nil)
        case .history: return (.history, nil)
        case .dictionary: return (.dictionary, nil)
        case .hotkey: return (.settings, .dictation)
        case .feature, .appEnhancement: return (.settings, .cleanup)
        case .model: return (.settings, .models)
        case .permissions: return (.settings, .permissions)
        case .about: return (.settings, .advanced)
        case .general:
            switch target.section {
            case .generalAudio, .generalTranscriptionUI, .generalLanguages: return (.settings, .dictation)
            case .generalLogging, .generalAdvanced, .generalProxy: return (.settings, .advanced)
            default: return (.settings, .general)
            }
        }
    }
}
