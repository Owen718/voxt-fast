import SwiftUI

struct SettingsPage: View {
    @ObservedObject var model: MainWindowModel
    @AppStorage(AppPreferenceKey.interfaceLanguage) private var interfaceLanguage = AppInterfaceLanguage.system.rawValue

    var body: some View {
        PageContainer(title: AppLocalization.localizedString("Settings"), scrollTarget: $model.settingsAnchor) {
            DictationSection().id(SettingsAnchor.dictation)
            CleanupSection().id(SettingsAnchor.cleanup)
            ModelsSection(mlxManager: model.mlxModelManager, llmManager: model.customLLMManager)
                .id(SettingsAnchor.models)
            PermissionsSection().id(SettingsAnchor.permissions)
            GeneralSection().id(SettingsAnchor.general)
            PrivacySection(historyStore: model.historyStore).id(SettingsAnchor.privacy)
            AdvancedSection(model: model).id(SettingsAnchor.advanced)
            SettingsAboutLine()
        }
        .id(interfaceLanguage)
    }
}
